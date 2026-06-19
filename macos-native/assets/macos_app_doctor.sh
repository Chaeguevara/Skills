#!/usr/bin/env bash
#
# macos_app_doctor.sh — heuristic diagnostic for a macOS app that "builds but
# shows no window / is alive but invisible / pins 100% CPU".
#
# This is a HEURISTIC helper, not a verdict: it gathers the four signals
# (process state/CPU, stack sample, on-screen window bounds, external-display
# hint) so you can route to the right fix shard. False flags are possible.
#
# Usage:
#   macos_app_doctor.sh <AppNameOrPID>
#
#   <AppNameOrPID>  a numeric PID, or a substring of the app/process name
#                   (resolved via pgrep/ps). e.g. 4231  or  "Cadence"
#
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "usage: macos_app_doctor.sh <AppNameOrPID>" >&2
  echo "  <AppNameOrPID>  a numeric PID, or an app/process name substring" >&2
  echo "" >&2
  echo "  heuristic diagnostic — gathers ps state/CPU, a stack sample," >&2
  echo "  on-screen window bounds (CGWindowList), and an external-display" >&2
  echo "  capture hint. Flags are best-effort; verify before acting." >&2
  exit 1
fi

ARG="$1"

# ---- resolve PID -----------------------------------------------------------
# Accept a numeric PID directly, otherwise match a process-name substring.
if [[ "$ARG" =~ ^[0-9]+$ ]]; then
  PID="$ARG"
  if ! ps -p "$PID" -o pid= >/dev/null 2>&1; then
    echo "no process with PID $PID is running"
    exit 0
  fi
  NEEDLE="$ARG"
else
  NEEDLE="$ARG"
  PID="$(pgrep -f "$NEEDLE" 2>/dev/null | head -1 || true)"
  if [[ -z "${PID:-}" ]]; then
    echo "no running process matches '${NEEDLE}' (pgrep/ps found nothing)"
    echo "  → if the app never launched, check crash logs:"
    echo "    ls -lt ~/Library/Logs/DiagnosticReports/ | grep -i '${NEEDLE}'"
    exit 0
  fi
fi

echo "== resolved PID: ${PID} (from '${ARG}') =="
echo ""

# ---- 1. process state + CPU ------------------------------------------------
echo "== 1. process state + CPU =="
ps -p "$PID" -o pid,state,%cpu,%mem,command 2>/dev/null || {
  echo "  (process ${PID} vanished)"
  exit 0
}

# Flag runaway CPU (heuristic: > 80%). %cpu is the 3rd column.
CPU="$(ps -p "$PID" -o %cpu= 2>/dev/null | tr -d ' ' || echo 0)"
CPU_INT="${CPU%%.*}"
if [[ -n "${CPU_INT:-}" && "${CPU_INT}" =~ ^[0-9]+$ && "${CPU_INT}" -ge 80 ]]; then
  echo "  <<< FLAG: runaway CPU (~${CPU}%) — likely an infinite layout loop; inspect the stack below"
fi
echo ""

# ---- 2. stack sample -------------------------------------------------------
echo "== 2. stack sample (2s) — note: 'sample' may prompt for permission =="
# Head only — the Call graph leaf is the hot spot. -mayDie tolerates exit.
if sample "$PID" 2 -mayDie 2>/dev/null | head -40; then
  :
else
  echo "  (sample failed — may need permission, or the process exited)"
fi
echo ""

# ---- 3. on-screen window bounds (CGWindowList) -----------------------------
echo "== 3. on-screen window bounds for owner containing '${NEEDLE}' =="
NEEDLE="$NEEDLE" swift -e '
import CoreGraphics
import Foundation

let needle = ProcessInfo.processInfo.environment["NEEDLE"] ?? ""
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
    if width == 0 || height == 0 { flags.append("FLAG: 0x0 window") }
    if x < 0 || y < 0 || x > 20000 || y > 20000 { flags.append("FLAG: off-screen origin") }
    let suffix = flags.isEmpty ? "" : "  <<< " + flags.joined(separator: " ; ")
    print("window=\"\(name)\" x=\(x) y=\(y) width=\(width) height=\(height)\(suffix)")
}
if !found {
    print("(no on-screen window found for owner containing \"\(needle)\" — window may not be created, or process is headless)")
}
' 2>/dev/null || echo "  (CGWindowList probe failed — 'swift' may be unavailable)"
echo ""

# ---- 4. external-display capture hint --------------------------------------
echo "== 4. external displays — capture hint (does NOT auto-capture) =="
swift -e '
import AppKit
let screens = NSScreen.screens
for (i, s) in screens.enumerated() {
    print("display \(i + 1): frame=\(s.frame) visibleFrame=\(s.visibleFrame)")
}
print("main=\(NSScreen.main?.frame ?? .zero)")
' 2>/dev/null || echo "  (could not enumerate screens)"
echo ""
echo "  if the window has an off-screen origin, the app may be on an external"
echo "  display you are not looking at. Capture a specific display (1=primary):"
echo "    screencapture -x -D 2 -t png /tmp/display2.png"
echo ""
echo "note: heuristic diagnostic — flags are best-effort. Route by the strongest"
echo "      signal: runaway CPU → app-launch-diagnosis (infinite loop); 0x0 →"
echo "      window sizing; off-screen origin → external display; no window →"
echo "      window creation / scene wiring."
