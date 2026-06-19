---
name: swiftui-rendering
description: SwiftUI view-layer 의 "보기엔 멀쩡한데 사용자한텐 안 먹는" 두 가지 함정을 증상별로 진단하고 맞는 fix shard 로 라우팅한다 — SwiftUI view-layer correctness (hit-test & legibility). (1) stroke-only shape 의 hit-test 가 그려진 선 픽셀에만 — `RoundedRectangle().strokeBorder(...)` / `.stroke(...)` 만 있는 "+Add" 카드 / outlined chip / empty-state CTA 는 내부가 hit area 0 이라 가운데·점선 사이를 탭하면 안 잡힘 ("히트박스가 너무 작다", "딱 그림 위를 눌러야만 된다", `Color.clear` + `.onTapGesture` 무반응) → `.contentShape(.rect(cornerRadius:N))` + near-invisible fill `Color(white:0.5, opacity:0.001)` → stroke-only-hittest. (2) tint-on-tint chip 글자가 안 보임 — `foregroundStyle(phase.tint)` + `background(phase.tint.opacity(0.12))` 처럼 surface 와 foreground 둘 다 같은 tint (특히 teal/cyan/yellow/mint), 또는 light tinted 위 `.secondary` text 가 wash-out ("글자가 안 보인다", "색이 똑같다", "watch 에선 보이는데 mac 에선 안 보임") → solid tint capsule + white bold text (Pattern A), body 는 `.primary` + `.semibold` (Pattern B) → tinted-chip-legibility. 트리거 — `strokeBorder`, `.stroke`, `.contentShape`, `Color.clear` + onTapGesture, `phase.tint.opacity`, `foregroundStyle(.secondary)`, "안 눌린다", "히트박스", "글자가 안 보인다", "색이 똑같다", WCAG contrast.
argument-hint: [symptom or .swift file]
allowed-tools: Read, Glob, Grep, Bash, Edit
---

# swiftui-rendering — view-layer correctness (hit-test & legibility)

Two "looks fine, fails the user" SwiftUI view-layer bugs. Route by symptom; fix from the shard. Both
are cross-platform (iOS/macOS/watchOS/visionOS). Fix from the shards, not memory.

## Trigger

- a card/chip/CTA that only responds when you tap *exactly on the drawn line* — center & dashed-gap misses ("안 눌린다", "히트박스가 너무 작다", `Color.clear` + `.onTapGesture` 무반응).
- a phase/status/category badge whose text is barely readable — same tint on surface and foreground, or `.secondary` washed out on a light tint ("글자가 안 보인다", "색이 똑같다", "mac 에선 안 보임").

## Diagnose first

Run `assets/swiftui_view_lint.sh <path>` — greps for stroke-only shapes / `Color.clear`+tap missing a `contentShape`, and tint-on-tint chip patterns. Heuristic; verify by eye + on a real device.

## Route

| symptom | fix | shard |
|---|---|---|
| stroke-only / `Color.clear` shape — hit area only on drawn pixels; center & padding & dashed gaps untappable | `.contentShape(.rect(cornerRadius:N))` after layout + near-invisible `Color(white:0.5, opacity:0.001)` fill in grids/scrolls | `references/stroke-only-hittest.md` |
| tint-on-tint chip / `.secondary` on light tint — text illegible (esp. teal/cyan/yellow/mint, light mode) | solid `phase.tint` capsule + white bold text (A); `.primary` + `.semibold` body (B); `.regularMaterial` surface (C); verify ≥4.5:1 | `references/tinted-chip-legibility.md` |

## Notes

- Hit-test: SwiftUI hits only *drawn pixels*; `Color.clear` is hit area 0 (opacity 0 = "not there"), any positive alpha revives it. `.contentShape` defines the hit shape explicitly — apply it *after* frame/padding.
- Legibility: same-tint surface+foreground rarely clears WCAG 1.5:1; white-on-saturated or system `.primary` always passes. Test light mode + LCD, not just dark/OLED.
- Related (other-framework hit-test): `leaflet-marker-hitbox` skill (radius ≤4 markers). Cross-platform modifier caveats: `../apple-build/references/cross-platform-modifiers.md`.
