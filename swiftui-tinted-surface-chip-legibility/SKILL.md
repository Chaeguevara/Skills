---
name: swiftui-tinted-surface-chip-legibility
description: SwiftUI 에서 phase / category / 상태 뱃지를 tint-on-tint 로 그리면 거의 안 보임 — 특히 teal / cyan / yellow 처럼 명도 높은 색을 `phase.tint.opacity(0.12)` 같은 soft surface 위에 같은 tint 의 foreground 로 얹으면 사용자한테 "글자가 안 보인다" / "색이 똑같다" 컴플레인 나옴. 비슷한 함정 — `.secondary` (system gray) text 를 light tinted background 위에 쓰면 light mode 에서 wash-out. 트리거 — phase chip / category badge / status pill 그릴 때, tint 색을 surface + foreground 둘 다에 쓰는 패턴 (`background(phase.tint.opacity(0.12))` + `foregroundStyle(phase.tint)`), 사용자가 "글자가 안 보인다" / "색깔이 비슷하다" / "watch 에선 잘 보이는데 mac 에선 안 보인다", teal/cyan/yellow 같이 명도 높은 brand color 쓸 때. 한 줄 fix — chip 은 solid `phase.tint` capsule + white text + bold weight. body text 는 `.primary` + `.semibold`, `.secondary` 회피.
---

# Tint-on-tint chip — 안 보이는 글자

## 증상

```swift
HStack {
    Image(systemName: phase.symbolName)
    Text(phase.localizedTitle)
}
.foregroundStyle(phase.tint)                    // ❌ tint text
.background(phase.tint.opacity(0.12))            // ❌ tint surface
```

- 한 모니터에서는 보이는데 다른 모니터/해상도에선 거의 안 보임
- 사용자: "글자가 너무 흐릿하다", "색이 똑같아 보인다"
- 특히 **teal / cyan / yellow / mint** — 명도가 높아서 0.12 surface + full tint text 의 contrast 가 너무 낮음
- watch (always-on display) 에선 잘 보이는데 mac 에선 안 보임 — watch 의 OLED contrast 가 워낙 강해서 가려졌던 문제
- light mode 에서 더 심함 (dark mode 는 surface 가 어두워서 contrast 가 그나마 생김)

비슷한 함정 — `.foregroundStyle(.secondary)` (system gray) 를 light tinted background 위에 두면 light mode 에서 wash-out. body text 같은 중요한 caption 에 `.secondary` 쓰면 안 됨.

## 왜

`phase.tint` 가 `Color.teal` 같은 system color 면 light mode 에서 보통 R/G/B 가 모두 0.4~0.7 사이. 그걸 `.opacity(0.12)` 로 깔면 surface 는 거의 흰색에 가까운 옅은 tint — 그 위에 같은 색의 full-strength text 를 얹으면 WCAG contrast 비율이 1.5:1 도 안 나옴 (AA pass 는 4.5:1, AAA 는 7:1).

`.secondary` 도 비슷 — light mode 에서 약 60% gray. 이게 옅은 tinted background 위에 가면 거의 묻힘.

## 한 줄 fix — 세 가지 패턴 중 하나

### Pattern A — solid tint capsule + white text (chip 류)

가장 안전. phase / status badge 처럼 정보 밀도 낮은 chip 에 적합.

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

### Pattern B — `.primary` + `.semibold` (body text 류)

상태 caption / 설명문 처럼 글 양 많고 brand 색 안 쓰는 게 어울리는 경우.

```swift
Text(phase.localizedAction(for: workMode))
    .font(.title3.weight(.semibold))                  // ✅ 굵게
    .foregroundStyle(.primary)                        // ✅ system primary
    // ❌ .foregroundStyle(.secondary) — light tinted 위에서 wash-out
    // ❌ .foregroundStyle(phase.tint) — tint-on-tint
```

`.primary` 는 light mode 에선 거의 검정, dark mode 에선 거의 흰색 — system 이 항상 contrast 챙김. `.semibold` weight 가 더해지면 옅은 surface 위에서도 또렷.

### Pattern C — `.regularMaterial` background

surface 자체를 tint 가 아닌 vibrancy material 로 띄워서 시각적 lift 만 주고, text 는 자유롭게.

```swift
VStack { ... }
    .padding(16)
    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
// text 는 .primary 든 phase.tint 든 자유 — material 이 contrast 만들어줌
```

phase color 를 살리고 싶은데 chip 으로 좁히기 싫을 때.

## 흔한 함정

- ❌ **`phase.tint.opacity(0.8)` 로 surface 진하게** — 진하게 한다고 contrast 안 생김 (text 도 같은 tint 라). text 를 white 로 바꿔야 함.
- ❌ **`.foregroundStyle(.secondary)` 를 모든 caption 에** — light mode + 옅은 surface 조합에서 wash-out. 정말 부차적인 정보만.
- ❌ **`opacity(0.6)` 으로 text 흐리게** — 사용성 더 떨어짐. 가독성은 contrast 로 해결, opacity 는 hierarchy 도구로만.
- ❌ **dark mode 만 테스트** — 위에 썼듯 dark mode 는 surface 가 자체 contrast 있어서 가려짐. **light mode + 야외 햇빛 simulation** (Xcode Environment Overrides) 까지 봐야 함.
- ❌ **watch 에서 잘 보인다고 mac 에서 잘 보인다 착각** — OLED 의 명암비는 LCD 대비 50배 이상. watch 에서 통과해도 mac 에선 fail 흔함.
- ❌ **`.primary` 도 light surface 위에선 안 보일 수 있다고 생각** — `.primary` 는 system 이 background 와의 contrast 를 보장. 안 보이면 거의 항상 `weight` 가 부족하거나 폰트 사이즈가 작아서.

## 빠른 contrast 검증

- macOS 의 **Digital Color Meter** 로 surface 와 text 의 RGB 찍어서 https://webaim.org/resources/contrastchecker/ 에 넣어보기 — 4.5:1 미만이면 fail.
- Xcode Preview 에서 light + dark 둘 다 미리보기 — `#Preview { MyView().preferredColorScheme(.light) }` + 별도 `.dark`.
- Accessibility Inspector 의 "Color Contrast" 검사 — 실기기 / simulator 에서 실시간으로 fail 표시.

## 실제 fix 예시 (cadence/timer 프로젝트)

before:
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

## Cross-project

색 시스템 가진 모든 SwiftUI 앱 — habit tracker, calendar, finance, status dashboard 등. 특히 brand color 가 teal / mint / yellow 처럼 명도 높은 곳. iOS Health 앱 / Fitness 앱이 reference — solid color chip 위주, soft tint 는 큰 background 에만, text 는 거의 항상 white 또는 .primary.

## 관련 skill

- `[[swiftui-cross-platform-conditional-modifiers]]` — symbolEffect, weight 같은 modifier 가 platform 별로 다를 때 (chip 패턴은 cross-platform 안전)
