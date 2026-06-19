#!/usr/bin/env bash
#
# window_doctor.sh — diagnose a macOS SwiftUI window's real on-screen bounds
# and its persisted NSWindow Frame before guessing at a fix.
#
# Usage:
#   window_doctor.sh <AppName> [bundleId]
#
#   <AppName>   substring of the app's CGWindowOwnerName (e.g. "Cadence", "MyApp")
#   [bundleId]  optional bundle id (e.g. com.example.MyApp) to read the
#               persisted "NSWindow Frame ..." line(s) from the prefs plist
#
# Flags reported:
#   - 0x0 window (width or height == 0)        → defaultsize OR menubarextra-timelineview case
#   - off-screen origin (negative or huge x/y) → offscreen-restore case
#
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "usage: window_doctor.sh <AppName> [bundleId]" >&2
  echo "  <AppName>   substring of the app's window owner name (e.g. Cadence)" >&2
  echo "  [bundleId]  optional bundle id (e.g. com.example.MyApp) for persisted frame" >&2
  exit 1
fi

APP_NAME="$1"
BUNDLE_ID="${2:-}"

echo "== on-screen window bounds for owner containing '${APP_NAME}' =="

# CGWindowList probe: filter to the app, print x/y/width/height, flag 0x0 and off-screen.
APP_NAME="$APP_NAME" swift -e '
import CoreGraphics
import Foundation

let needle = ProcessInfo.processInfo.environment["APP_NAME"] ?? ""
let infos = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as! [[String: Any]]
var found = false
for w in infos where (w["kCGWindowOwnerName"] as? String ?? "").contains(needle) {
    found = true
    let name = (w["kCGWindowName"] as? String) ?? ""
    let b = (w["kCGWindowBounds"] as? [String: Any]) ?? [:]
    let x = (b["X"] as? CGFloat) ?? 0
    let y = (b["Y"] as? CGFloat) ?? 0
    let width = (b["Width"] as? CGFloat) ?? 0
    let height = (b["Height"] as? CGFloat) ?? 0
    var flags: [String] = []
    if width == 0 || height == 0 { flags.append("FLAG: 0x0 window (defaultsize or menubarextra-timelineview case)") }
    if x < 0 || y < 0 || x > 20000 || y > 20000 { flags.append("FLAG: off-screen origin (offscreen-restore case)") }
    let suffix = flags.isEmpty ? "" : "  <<< " + flags.joined(separator: " ; ")
    print("window=\"\(name)\" x=\(x) y=\(y) width=\(width) height=\(height)\(suffix)")
}
if !found {
    print("(no on-screen window found for owner containing \"\(needle)\" — process may not be running, or window is off the CGWindowList)")
}
'

if [[ -z "${BUNDLE_ID}" ]]; then
  echo ""
  echo "(no bundleId given — skipping persisted NSWindow Frame read; pass it as the 2nd arg)"
  exit 0
fi

echo ""
echo "== persisted 'NSWindow Frame ...' for bundle '${BUNDLE_ID}' =="

SANDBOXED_PLIST="${HOME}/Library/Containers/${BUNDLE_ID}/Data/Library/Preferences/${BUNDLE_ID}.plist"
NONSANDBOXED_PLIST="${HOME}/Library/Preferences/${BUNDLE_ID}.plist"

read_frames() {
  local plist="$1"
  local label="$2"
  if [[ ! -f "${plist}" ]]; then
    echo "  ${label}: (not found: ${plist})"
    return 0
  fi
  echo "  ${label}: ${plist}"
  # `defaults read` dumps every key=value; grep the NSWindow Frame lines.
  local domain="${plist%.plist}"
  local out
  if out="$(defaults read "${domain}" 2>/dev/null | grep -i 'NSWindow Frame' || true)"; then
    if [[ -n "${out}" ]]; then
      echo "${out}" | sed 's/^/    /'
    else
      # Fallback: enumerate keys via PlistBuddy and print matching ones.
      local keys
      keys="$(/usr/libexec/PlistBuddy -c 'Print' "${plist}" 2>/dev/null | grep -i 'NSWindow Frame' || true)"
      if [[ -n "${keys}" ]]; then
        echo "${keys}" | sed 's/^/    /'
      else
        echo "    (no 'NSWindow Frame' key found — window frame not persisted yet)"
      fi
    fi
  fi
}

read_frames "${SANDBOXED_PLIST}" "sandboxed"
read_frames "${NONSANDBOXED_PLIST}" "non-sandboxed"

echo ""
echo "note: persisted frame format is 'originX originY width height screenOriginX screenOriginY screenWidth screenHeight'."
echo "      a negative originX/originY means the window was last placed on an external monitor (offscreen-restore case)."
echo "      to reset (loses the user's chosen position): defaults delete <domain> 'NSWindow Frame <sceneId>'"
