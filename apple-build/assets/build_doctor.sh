#!/usr/bin/env bash
#
# build_doctor.sh — heuristic diagnostic for Apple / Xcode build & project-config
# pitfalls (wrong toolchain / DEVELOPER_DIR, wrong SDK, SourceKit stale modules).
#
# This is a HEURISTIC helper, not a verdict: it gathers signals (active toolchain,
# installed Xcodes, SDKs, build success) so you can route to the right fix shard.
# False flags are possible — verify before acting.
#
# Usage:
#   build_doctor.sh xcode               show active toolchain + installed Xcodes + override one-liner
#   build_doctor.sh sdks                run `xcodebuild -showsdks` (destination/SDK confusion)
#   build_doctor.sh stale [scheme]      print the "trust xcodebuild over SourceKit" rule;
#                                       with a scheme, run a dry `xcodebuild build` and report SUCCEEDED/FAILED
#
set -euo pipefail

usage() {
  echo "usage: build_doctor.sh <subcommand> [arg]" >&2
  echo "" >&2
  echo "  xcode               print 'xcode-select -p', the active DEVELOPER_DIR," >&2
  echo "                      list installed /Applications/Xcode*.app, and the" >&2
  echo "                      DEVELOPER_DIR override one-liner." >&2
  echo "  sdks                run 'xcodebuild -showsdks' (helps destination/SDK confusion)." >&2
  echo "  stale [scheme]      echo the rule 'if xcodebuild SUCCEEDS, a SourceKit" >&2
  echo "                      No such module is a stale false alarm — trust the build';" >&2
  echo "                      with a scheme, run a dry xcodebuild build and report SUCCEEDED/FAILED." >&2
  echo "" >&2
  echo "  heuristic diagnostic — signals are best-effort, verify before acting." >&2
  exit 1
}

if [[ $# -lt 1 ]]; then
  usage
fi

SUB="$1"

case "$SUB" in
  # ---- xcode: active toolchain + installed Xcodes + override one-liner ------
  xcode)
    echo "== active toolchain (xcode-select -p) =="
    xcode-select -p 2>&1 || true
    echo ""

    echo "== current DEVELOPER_DIR env =="
    if [[ -n "${DEVELOPER_DIR:-}" ]]; then
      echo "DEVELOPER_DIR=${DEVELOPER_DIR}"
    else
      echo "(DEVELOPER_DIR is unset — xcodebuild follows xcode-select -p above)"
    fi
    echo ""

    echo "== installed Xcodes (/Applications/Xcode*.app) =="
    FOUND=0
    for app in /Applications/Xcode*.app; do
      if [[ -d "$app" ]]; then
        FOUND=1
        echo "  $app  ->  $app/Contents/Developer"
      fi
    done
    if [[ "$FOUND" -eq 0 ]]; then
      echo "  (none found under /Applications/Xcode*.app)"
    fi
    echo ""

    echo "== override one-liner (no sudo, no global change, applies to that command only) =="
    echo "  DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild ..."
    echo "  # beta:"
    echo "  DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer xcodebuild ..."
    echo ""

    ACTIVE="$(xcode-select -p 2>/dev/null || true)"
    if [[ "$ACTIVE" == *CommandLineTools* ]]; then
      echo "  <<< FLAG: active dir is CommandLineTools — 'xcodebuild' will error"
      echo "      'tool requires Xcode'. Use the DEVELOPER_DIR override above"
      echo "      (see references/developer-dir-override.md)."
    fi
    ;;

  # ---- sdks: installed SDKs -------------------------------------------------
  sdks)
    echo "== xcodebuild -showsdks =="
    if ! xcodebuild -showsdks 2>&1; then
      echo "  (xcodebuild -showsdks failed — toolchain may be CommandLineTools;" >&2
      echo "   try: build_doctor.sh xcode  then the DEVELOPER_DIR override)" >&2
    fi
    ;;

  # ---- stale: SourceKit vs xcodebuild rule (+ optional dry build) -----------
  stale)
    echo "== SourceKit 'No such module' rule =="
    echo "  If 'xcodebuild' SUCCEEDS, a SourceKit \"No such module 'X'\" is a stale"
    echo "  false alarm — trust the build. Do NOT delete the import or add"
    echo "  #if canImport(). See references/sourcekit-stale-module.md."
    echo ""

    SCHEME="${2:-}"
    if [[ -z "$SCHEME" ]]; then
      echo "  (no scheme given — pass a scheme to run a dry build:"
      echo "     build_doctor.sh stale MyApp-watchOS )"
      exit 0
    fi

    echo "== dry build for scheme '${SCHEME}' =="
    BUILD_OUT="$(DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}" \
      xcodebuild -scheme "$SCHEME" -configuration Debug \
      CODE_SIGNING_ALLOWED=NO build 2>&1 | tail -20 || true)"
    echo "$BUILD_OUT"
    echo ""
    if echo "$BUILD_OUT" | grep -q "BUILD SUCCEEDED"; then
      echo "  <<< SUCCEEDED — any SourceKit 'No such module' is stale; ignore it."
    elif echo "$BUILD_OUT" | grep -q "BUILD FAILED"; then
      echo "  <<< FAILED — this is a real build error, not a SourceKit false alarm."
    else
      echo "  <<< inconclusive — no BUILD SUCCEEDED/FAILED marker (scheme/project may be wrong)."
    fi
    ;;

  *)
    echo "unknown subcommand: $SUB" >&2
    echo "" >&2
    usage
    ;;
esac
