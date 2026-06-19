#!/usr/bin/env bash
# swift6_doctor.sh — surface the two Swift 6 strict-concurrency error classes.
# Heuristic (grep/build based); false positives possible. See ../SKILL.md for the fixes.
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage: swift6_doctor.sh <subcommand> [args]
  intents <path>     grep Swift files under <path> for AppIntent `static var` metadata
                     (the "Static property ... nonisolated global shared mutable state" cause)
  sending [scheme]   print the sending-error rule; with a scheme, build & grep for
                     "sending 'X' risks causing data races"
heuristic — verify hits by eye; fixes in references/appintent-static-let.md and
references/sending-non-sendable.md
EOF
  exit 1
}

[ $# -ge 1 ] || usage
cmd="$1"; shift || true

case "$cmd" in
  intents)
    [ $# -ge 1 ] || { echo "intents needs a <path>" >&2; usage; }
    path="$1"
    echo "== AppIntent 'static var' metadata (should be 'static let') under $path =="
    # title/description/openAppWhenRun/parameterSummary declared as static var
    grep -rnE 'static[[:space:]]+var[[:space:]]+(title|description|openAppWhenRun|parameterSummary|appShortcuts)[[:space:]]*[:=]' \
      --include='*.swift' "$path" || echo "(no static-var intent metadata found — clean, or check extension targets separately)"
    echo
    echo "fix: change each 'static var' -> 'static let' (references/appintent-static-let.md). Re-check widget/App Clip/Watch extension targets — they compile separately."
    ;;
  sending)
    echo "== rule =="
    echo "A value crossing an actor boundary must be Sendable. Apple omits Sendable on some"
    echo "thread-safe types (Activity<T>, WCSession, CBPeripheral). 'Any'-payloads ([String: Any])"
    echo "can never be Sendable. Fix: @retroactive @unchecked Sendable (Apple type, passes the 3-check)"
    echo "or a local 'struct Box: @unchecked Sendable' / extract Sendable values (references/sending-non-sendable.md)."
    if [ $# -ge 1 ]; then
      scheme="$1"
      echo
      echo "== building scheme '$scheme' and grepping for sending errors =="
      DEVELOPER_DIR="${DEVELOPER_DIR:-$(xcode-select -p 2>/dev/null || true)}" \
        xcodebuild -scheme "$scheme" -destination 'generic/platform=iOS Simulator' \
        CODE_SIGNING_ALLOWED=NO build 2>&1 \
        | grep -E "sending .* risks causing data races" || echo "(no sending errors in build output — clean, or build failed earlier; run the full build to confirm)"
    fi
    ;;
  *)
    echo "unknown subcommand: $cmd" >&2; usage ;;
esac
