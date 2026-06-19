#!/usr/bin/env bash
#
# text_input_lint.sh — heuristic static check for the four swiftui-text-input pitfalls.
#
# Usage:
#   text_input_lint.sh <path-to-swift-file-or-dir>
#
#   <path>  a .swift file, or a directory containing .swift files (searched recursively)
#
# It greps the Swift source and reports LIKELY instances of each pitfall:
#   1. multi-line TextField(... axis:) / TextEditor  → macOS Return-commit risk
#                                                       (references/texteditor-vs-textfield.md)
#   2. closure Binding(get:set:) near .sheet/.alert/.fileExporter/Form modifier
#                                                     → type-check-timeout risk
#                                                       (references/form-binding-typecheck.md)
#   3. List(selection: $x) where x is NOT declared Optional
#                                                     → iOS List selection risk
#                                                       (references/list-selection-optional.md)
#   4. a .sheet/.popover whose content is just a single TextField
#                                                     → inline pattern suggested
#                                                       (references/inline-vs-sheet.md)
#
# This is a HEURISTIC linter — false positives are expected and OK. It points you at
# spots to review; it does not prove a bug. Always confirm against the shard.
#
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "usage: text_input_lint.sh <path-to-swift-file-or-dir>" >&2
  echo "  heuristic linter for the 4 swiftui-text-input pitfalls (false positives OK)" >&2
  exit 1
fi

TARGET="$1"

if [[ ! -e "${TARGET}" ]]; then
  echo "error: path not found: ${TARGET}" >&2
  exit 1
fi

# Build the list of .swift files to scan (file → itself; dir → recurse).
if [[ -d "${TARGET}" ]]; then
  if ! find "${TARGET}" -type f -name '*.swift' -print -quit | grep -q .; then
    echo "(no .swift files found under ${TARGET})"
    exit 0
  fi
fi

# Helper: grep -rnE over .swift only; never fail the script when there are no matches.
scan() {
  # $1 = extended regex
  grep -rnE --include='*.swift' "$1" "${TARGET}" 2>/dev/null || true
}

echo "== swiftui-text-input lint: ${TARGET} =="
echo "   (heuristic — false positives expected; confirm against the matching shard)"
echo ""

# ---------------------------------------------------------------------------
echo "## [1] macOS Return-commit risk — multi-line TextField(axis:) / TextEditor"
echo "       → references/texteditor-vs-textfield.md"
HIT1="$(scan 'TextField\(.*axis:|TextEditor\b')"
if [[ -n "${HIT1}" ]]; then
  echo "${HIT1}" | sed 's/^/  /'
  echo "  NOTE: on macOS, TextField(axis:.vertical) Return = commit (no newline)."
  echo "        use #if os(macOS) TextEditor; verify a Return-handling note exists."
else
  echo "  (none found)"
fi
echo ""

# ---------------------------------------------------------------------------
echo "## [2] type-check-timeout risk — closure Binding(get:set:) in a modifier chain"
echo "       → references/form-binding-typecheck.md"
HIT2="$(scan 'Binding\(\s*get:')"
if [[ -n "${HIT2}" ]]; then
  echo "${HIT2}" | sed 's/^/  /'
  echo "  NOTE: closure Binding(get:set:) passed to .sheet/.alert/.fileExporter/Form"
  echo "        can blow the Swift type-checker budget (\"unable to type-check this"
  echo "        expression\" + bogus \"Cannot find type\" domino). Hoist to @State Bool."
  # Surface the modifiers that make this dangerous, if present nearby.
  HIT2B="$(scan '\.(fileExporter|sheet|alert|popover)\(')"
  if [[ -n "${HIT2B}" ]]; then
    echo "  presentation modifiers in scope (higher risk if a closure-Binding feeds these):"
    echo "${HIT2B}" | sed 's/^/    /'
  fi
else
  echo "  (none found)"
fi
echo ""

# ---------------------------------------------------------------------------
echo "## [3] iOS List selection risk — List(selection: \$x) with non-Optional x"
echo "       → references/list-selection-optional.md"
HIT3="$(scan 'List\(.*selection:\s*\$')"
if [[ -n "${HIT3}" ]]; then
  echo "${HIT3}" | sed 's/^/  /'
  echo "  NOTE: iOS single-select List needs Binding<Element?> (Optional). Check that"
  echo "        each \$state above is declared '@State var state: T? = ...' (with a ?? fallback)."
  echo "        non-Optional T compiles only on macOS → 'unavailable in iOS'."
  # Flag obviously non-Optional selection @State decls (no trailing ? before =).
  HIT3B="$(scan '@State[^=]*\bvar\s+\w*[Ss]elect\w*\s*:\s*[A-Za-z0-9_.<>]+\s*=')"
  if [[ -n "${HIT3B}" ]]; then
    echo "  selection-like @State decls to verify Optional-ness:"
    echo "${HIT3B}" | sed 's/^/    /'
  fi
else
  echo "  (none found)"
fi
echo ""

# ---------------------------------------------------------------------------
echo "## [4] inline-vs-sheet — .sheet/.popover whose only content is a TextField"
echo "       → references/inline-vs-sheet.md"
HIT4="$(scan '\.(sheet|popover)\(')"
if [[ -n "${HIT4}" ]]; then
  echo "${HIT4}" | sed 's/^/  /'
  echo "  NOTE: if a .sheet/.popover content is just a single short TextField, prefer an"
  echo "        inline TextField + @FocusState capsule (one less surface, one keypress)."
  echo "        review each: does the presented content hold only one short single value?"
else
  echo "  (none found)"
fi
echo ""

echo "== done — heuristic results above; confirm each against its shard before editing. =="
