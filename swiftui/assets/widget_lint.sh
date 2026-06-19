#!/usr/bin/env bash
#
# widget_lint.sh — heuristic static check for the four Apple widget / Live
# Activity pitfalls this skill routes:
#
#   1. ActivityKit Activity.update(_:) without a debounce  -> live-activity-debounce
#   2. Text(timerInterval:) self-ticking timer             -> text-timerinterval
#   3. Image(systemName:) numeric interpolation > 50        -> sfsymbols-numeric-range
#   4. WidgetCenter / Activity.update without an App Group  -> version-counter-bridge
#      store (UserDefaults(suiteName:))
#
# This is a HEURISTIC linter, not a verdict: it greps for risk patterns so you
# can route to the right fix shard. False positives are EXPECTED (e.g. a
# debounce may live in another file). Verify before acting.
#
# Usage:
#   widget_lint.sh <path-to-swift-file-or-dir>
#
set -euo pipefail

usage() {
  echo "usage: widget_lint.sh <path-to-swift-file-or-dir>" >&2
  echo "" >&2
  echo "  Scans Swift source for the four apple-widgets pitfalls:" >&2
  echo "    1. Activity.update( without a nearby debounce / lastPushAt" >&2
  echo "       -> references/live-activity-debounce.md" >&2
  echo "    2. Text(timerInterval ... self-ticking; verify countsDown: direction" >&2
  echo "       -> references/text-timerinterval.md" >&2
  echo "    3. Image(systemName: \"\\(...)\" + .circle.fill / digits > 50" >&2
  echo "       -> references/sfsymbols-numeric-range.md" >&2
  echo "    4. Activity.update / WidgetCenter / reloadTimelines without an" >&2
  echo "       App Group UserDefaults(suiteName: nearby" >&2
  echo "       -> references/version-counter-bridge.md" >&2
  echo "" >&2
  echo "  HEURISTIC — false positives are expected. Verify before acting." >&2
  exit 1
}

if [[ $# -lt 1 ]]; then
  usage
fi

TARGET="$1"
if [[ ! -e "$TARGET" ]]; then
  echo "no such file or directory: $TARGET" >&2
  exit 1
fi

# Common grep flags: recursive, line numbers, extended regex, only .swift.
GREP=(grep -rnE --include='*.swift')

echo "== apple-widgets heuristic lint: ${TARGET} =="
echo "   (false positives expected — verify before acting)"
echo ""

# ---- 1. Activity.update( without a debounce -------------------------------
echo "== 1. ActivityKit Activity.update( — budget throttle risk =="
echo "   fix shard: references/live-activity-debounce.md"
UPDATE_HITS="$("${GREP[@]}" 'Activity\.update\(' "$TARGET" 2>/dev/null || true)"
if [[ -n "$UPDATE_HITS" ]]; then
  echo "$UPDATE_HITS"
  if "${GREP[@]}" -q 'lastPushAt|pushDebounce|debounce' "$TARGET" 2>/dev/null; then
    echo "   note: a debounce / lastPushAt token exists somewhere in scope — may already be guarded."
  else
    echo "   <<< FLAG: no 'lastPushAt' / 'debounce' token nearby — possible update-budget throttle risk."
  fi
else
  echo "   (none found)"
fi
echo ""

# ---- 2. Text(timerInterval ... self-ticking timer -------------------------
echo "== 2. Text(timerInterval — self-ticking timer =="
echo "   fix shard: references/text-timerinterval.md"
TIMER_HITS="$("${GREP[@]}" 'Text\(\s*timerInterval' "$TARGET" 2>/dev/null || true)"
if [[ -n "$TIMER_HITS" ]]; then
  echo "$TIMER_HITS"
  echo "   note: self-ticking (no push needed). Verify countsDown: direction and a"
  echo "         finite ClosedRange<Date> upper bound (not .distantFuture)."
else
  echo "   (none found)"
fi
echo ""

# ---- 3. Image(systemName:) numeric interpolation > 50 ---------------------
echo "== 3. Image(systemName:) numeric interpolation — SF Symbols 0-50 range =="
echo "   fix shard: references/sfsymbols-numeric-range.md"
# Interpolated systemName: an Image(systemName: "...\(...)...") with .circle.fill
# (or a literal number > 50). Heuristic: flag interpolation combined with the
# .circle.fill suffix, OR a literal 2+ digit number circle/square symbol.
INTERP_HITS="$("${GREP[@]}" 'Image\(systemName:\s*"[^"]*\\\(' "$TARGET" 2>/dev/null || true)"
LITERAL_HITS="$("${GREP[@]}" 'systemName:\s*"[0-9]{2,}\.(circle|square)' "$TARGET" 2>/dev/null || true)"
SF_HITS=""
if [[ -n "$INTERP_HITS" ]]; then
  # Narrow interpolation hits to those also mentioning .circle.fill / .circle / .square.
  CIRCLE_INTERP="$(printf '%s\n' "$INTERP_HITS" | grep -E '\.(circle|square)' || true)"
  if [[ -n "$CIRCLE_INTERP" ]]; then
    SF_HITS="$CIRCLE_INTERP"
  fi
fi
if [[ -n "$LITERAL_HITS" ]]; then
  SF_HITS="${SF_HITS:+$SF_HITS$'\n'}$LITERAL_HITS"
fi
if [[ -n "$SF_HITS" ]]; then
  echo "$SF_HITS"
  echo "   <<< FLAG: interpolated/large numeric circle/square symbol — SF Symbols"
  echo "       numeric series only exists 0-50. Use a semantic symbol or ZStack(circle+Text)."
else
  echo "   (none found)"
fi
echo ""

# ---- 4. WidgetCenter / Activity.update without an App Group store ---------
echo "== 4. app<->widget store bridge — App Group UserDefaults(suiteName:) =="
echo "   fix shard: references/version-counter-bridge.md"
BRIDGE_HITS="$("${GREP[@]}" 'Activity\.update|reloadTimelines|WidgetCenter' "$TARGET" 2>/dev/null || true)"
if [[ -n "$BRIDGE_HITS" ]]; then
  echo "$BRIDGE_HITS"
  if "${GREP[@]}" -q 'UserDefaults\(suiteName:' "$TARGET" 2>/dev/null; then
    echo "   note: an App Group UserDefaults(suiteName: exists in scope — bridge may be wired."
  else
    echo "   <<< FLAG: no App Group 'UserDefaults(suiteName:' nearby — app<->widget may not"
    echo "       share data. Widget is a separate process; bridge via App Group store."
  fi
else
  echo "   (none found)"
fi
echo ""

echo "note: heuristic linter — flags are best-effort, false positives expected."
echo "      Route by the strongest signal to the fix shard named under each section."
