#!/usr/bin/env bash
# swiftui_view_lint.sh — flag the two swiftui-rendering pitfalls in Swift source.
# Heuristic (grep); false positives expected. Fixes: references/stroke-only-hittest.md,
# references/tinted-chip-legibility.md.
set -euo pipefail

[ $# -ge 1 ] || { echo "usage: swiftui_view_lint.sh <path-to-swift-file-or-dir>   (heuristic; verify by eye + on device)" >&2; exit 1; }
path="$1"

echo "== 1. stroke-only / Color.clear shapes that may have a tiny hit area =="
echo "   (want a .contentShape(.rect...) after layout, or a near-invisible fill)"
grep -rnE 'strokeBorder|\.stroke\(|Color\.clear' --include='*.swift' "$path" 2>/dev/null \
  | grep -vE '\.contentShape' || echo "   (none — or already paired with .contentShape)"
echo
echo "   -> if any of the above is inside a Button/onTapGesture, add"
echo "      .contentShape(.rect(cornerRadius: N))  (+ Color(white:0.5, opacity:0.001) fill in grids)"

echo
echo "== 2. tint-on-tint chips / .secondary on tint (low contrast) =="
echo "   (same tint on foreground + surface, or washed-out .secondary)"
grep -rnE 'foregroundStyle\([^)]*\.tint\)|\.background\([^)]*\.tint\.opacity|foregroundStyle\(\.secondary\)' \
  --include='*.swift' "$path" 2>/dev/null || echo "   (none found)"
echo
echo "   -> chip: solid tint Capsule + .foregroundStyle(.white).bold (Pattern A);"
echo "      body: .primary + .semibold (Pattern B). Verify >=4.5:1 (WCAG AA) in light mode."
