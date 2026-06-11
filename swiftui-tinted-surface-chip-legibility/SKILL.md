---
name: swiftui-tinted-surface-chip-legibility
description: SwiftUI 에서 phase / category / 상태 뱃지를 tint-on-tint 로 그리면 거의 안 보임 — 특히 teal / cyan / yellow 처럼 명도 높은 색을 `phase.tint.opacity(0.12)` 같은 soft surface 위에 같은 tint 의 foreground 로 얹으면 사용자한테 "글자가 안 보인다" / "색이 똑같다" 컴플레인 나옴. 비슷한 함정 — `.secondary` (system gray) text 를 light tinted background 위에 쓰면 light mode 에서 wash-out. 트리거 — phase chip / category badge / status pill 그릴 때, tint 색을 surface + foreground 둘 다에 쓰는 패턴 (`background(phase.tint.opacity(0.12))` + `foregroundStyle(phase.tint)`), 사용자가 "글자가 안 보인다" / "색깔이 비슷하다" / "watch 에선 잘 보이는데 mac 에선 안 보인다", teal/cyan/yellow 같이 명도 높은 brand color 쓸 때. 한 줄 fix — chip 은 solid `phase.tint` capsule + white text + bold weight. body text 는 `.primary` + `.semibold`, `.secondary` 회피.
---

# Tint-on-tint chip — 안 보이는 글자

## Trigger

- 사용자 보고 (verbatim): "글자가 너무 흐릿하다" / "색이 똑같아 보인다" / "글자가 안 보인다" / "색깔이 비슷하다" / "watch 에선 잘 보이는데 mac 에선 안 보인다"
- 코드에 tint 를 surface + foreground 둘 다에 쓰는 패턴:
  ```swift
  HStack {
      Image(systemName: phase.symbolName)
      Text(phase.localizedTitle)
  }
  .foregroundStyle(phase.tint)                    // ❌ tint text
  .background(phase.tint.opacity(0.12))            // ❌ tint surface
  ```
- light tinted background 위 `.foregroundStyle(.secondary)` (system gray) 패턴
- **teal / cyan / yellow / mint** 같이 명도 높은 brand color 로 phase chip / category badge / status pill 을 그릴 때
- 한 모니터에서는 보이는데 다른 모니터/해상도에선 거의 안 보임; light mode 에서 더 심함

## Steps

1. UI 요소 종류로 패턴을 고른다 (정확히 하나):
   - phase / status badge 처럼 정보 밀도 낮은 chip → **Pattern A**
   - 상태 caption / 설명문 처럼 글 양 많고 brand 색 안 쓰는 게 어울리는 경우 → **Pattern B**
   - phase color 를 살리고 싶은데 chip 으로 좁히기 싫을 때 (큰 container) → **Pattern C**
2. **Pattern A — solid tint capsule + white text** (가장 안전):
   ```swift
   HStack(spacing: 4) {
       Image(systemName: phase.symbolName(for: workMode))
           .symbolEffect(.bounce, options: .nonRepeating, value: phase)
       Text(phase.localizedTitle(for: workMode))
   }
   .font(.footnote.weight(.bold))
   .foregroundStyle(.white)                              // ✅ white
   .padding(.horizontal, 10)
   .padding(.vertical, 4)
   .background {
       Capsule(style: .continuous).fill(phase.tint)      // ✅ solid tint
   }
   ```
   white text on saturated tint = 최소 3:1 contrast 보장. 어떤 phase color 라도 통과.
3. **Pattern B — `.primary` + `.semibold`** (body text 류):
   ```swift
   Text(phase.localizedAction(for: workMode))
       .font(.title3.weight(.semibold))                  // ✅ 굵게
       .foregroundStyle(.primary)                        // ✅ system primary
       // ❌ .foregroundStyle(.secondary) — light tinted 위에서 wash-out
       // ❌ .foregroundStyle(phase.tint) — tint-on-tint
   ```
   `.primary` 는 light mode 에선 거의 검정, dark mode 에선 거의 흰색 — system 이 항상 contrast 챙김. `.semibold` weight 가 더해지면 옅은 surface 위에서도 또렷.
4. **Pattern C — `.regularMaterial` background** (surface 를 vibrancy material 로, text 자유):
   ```swift
   VStack { ... }
       .padding(16)
       .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
   // text 는 .primary 든 phase.tint 든 자유 — material 이 contrast 만들어줌
   ```
5. contrast 검증:
   - macOS **Digital Color Meter** 로 surface 와 text 의 RGB 찍어서 https://webaim.org/resources/contrastchecker/ 에 넣기 — 4.5:1 미만이면 fail.
   - Xcode Preview 에서 light + dark 둘 다 미리보기 — `#Preview { MyView().preferredColorScheme(.light) }` + 별도 `.dark`.
   - Accessibility Inspector 의 "Color Contrast" 검사 — 실기기 / simulator 에서 실시간 fail 표시.
   - light mode + 야외 햇빛 simulation (Xcode Environment Overrides) 까지 본다.

## Expected result

- text/surface contrast ≥ 4.5:1 (WCAG AA; AAA 는 7:1) — webaim checker 통과.
- light mode + 낮은 명암비 LCD (mac) 에서도 chip 글자 또렷.
- Accessibility Inspector "Color Contrast" 검사 통과.

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| tint chip 글자 거의 안 보임 (특히 teal/cyan/yellow/mint) | `phase.tint` 가 `Color.teal` 같은 system color 면 light mode 에서 보통 R/G/B 가 모두 0.4~0.7. `.opacity(0.12)` surface 는 거의 흰색에 가까운 옅은 tint — 같은 색 full-strength text 와 WCAG contrast 1.5:1 도 안 나옴 (AA 4.5:1, AAA 7:1) | Pattern A (solid capsule + white text) |
| caption 이 light mode 에서 wash-out | `.secondary` 는 light mode 에서 약 60% gray — 옅은 tinted background 위에선 거의 묻힘 | Pattern B (`.primary` + `.semibold`) |
| watch 에선 잘 보이는데 mac 에선 안 보임 | watch 의 OLED 명암비가 LCD 대비 50배 이상 — 강한 contrast 가 문제를 가림 | mac/light mode 기준으로 Pattern A/B 적용 후 재검증 |
| dark mode 에선 괜찮은데 light mode 에서 fail | dark mode 는 surface 가 어두워서 contrast 가 그나마 생김 | light mode 로 검증 (Steps 5) |
| surface 를 `opacity(0.8)` 로 진하게 했는데 여전히 안 보임 | text 도 같은 tint 라 진하게 해도 contrast 안 생김 | text 를 white 로 (Pattern A) |
| `.primary` 인데도 안 보임 | `.primary` 는 system 이 background 와의 contrast 를 보장 — 안 보이면 거의 항상 `weight` 부족 또는 폰트 사이즈가 작아서 | weight 올리기 (`.semibold`/`.bold`) 또는 폰트 키우기 |

## Don't

- ❌ `phase.tint.opacity(0.8)` 로 surface 진하게 — contrast 안 생김. text 를 white 로 바꿔야 함.
- ❌ `.foregroundStyle(.secondary)` 를 모든 caption 에 — light mode + 옅은 surface 조합에서 wash-out. 정말 부차적인 정보만.
- ❌ `opacity(0.6)` 으로 text 흐리게 — 사용성 더 떨어짐. 가독성은 contrast 로 해결, opacity 는 hierarchy 도구로만.
- ❌ dark mode 만 테스트 — light mode + 야외 햇빛 simulation 까지.
- ❌ watch 에서 잘 보인다고 mac 에서 잘 보인다 착각 — OLED vs LCD.
- ❌ `.primary` 도 light surface 위에선 안 보일 수 있다고 단정해 tint 로 회귀 — `.primary` fail 은 weight/사이즈 문제.

## Notes

- 실제 fix 예시 (cadence/timer 프로젝트) — chip before:
  ```swift
  HStack { Image(...); Text(phase.localizedTitle) }
      .foregroundStyle(phase.tint)               // ← teal tint
      .background(phase.tint.opacity(0.12))      // ← teal surface, wash out
  ```
  after — Pattern A:
  ```swift
  HStack { Image(...); Text(phase.localizedTitle) }
      .font(.footnote.weight(.bold))
      .foregroundStyle(.white)
      .padding(.horizontal, 10).padding(.vertical, 4)
      .background { Capsule(style: .continuous).fill(phase.tint) }
  ```
  caption before:
  ```swift
  Text(phase.localizedAction)
      .foregroundStyle(.secondary)               // ← wash out on light cyan
  ```
  after — Pattern B:
  ```swift
  Text(phase.localizedAction)
      .font(.title3.weight(.semibold))
      .foregroundStyle(.primary)                 // ← system contrast 챙김
  ```
- Cross-project: 색 시스템 가진 모든 SwiftUI 앱 — habit tracker, calendar, finance, status dashboard 등. 특히 brand color 가 teal / mint / yellow 처럼 명도 높은 곳. iOS Health 앱 / Fitness 앱이 reference — solid color chip 위주, soft tint 는 큰 background 에만, text 는 거의 항상 white 또는 `.primary`.
- 관련: `[[swiftui-cross-platform-conditional-modifiers]]` — symbolEffect, weight 같은 modifier 가 platform 별로 다를 때 (chip 패턴은 cross-platform 안전).
