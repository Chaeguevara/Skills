---
name: swiftui-stroke-only-shape-hittest
description: SwiftUI `RoundedRectangle().strokeBorder(...)` 또는 `.stroke(...)` 만 적용된 shape 은 hit-test 영역이 *그려진 선 픽셀만* 있음 — 내부는 hit area 0. 그 안에 Button label / Image / Text 가 있어도 사용자가 점선 *사이* 의 빈 공간 또는 가운데를 탭하면 안 잡힘. "히트박스가 너무 작다", "딱 그림 위를 눌러야만 된다" 사용자 컴플레인. 트리거 — dashed border / outline 만 있는 "+Add" 카드 / placeholder 셀 / empty-state 액션, `Button { ... } label: { ... .background { RoundedRectangle(...).strokeBorder(...) } }` 패턴, `Color.clear` 만 깔고 hit-test 안 잡힌다고 한탄할 때, OnboardingView 같은 곳에서 카드 가운데가 안 눌릴 때. 한 줄 fix — `.contentShape(.rect(cornerRadius: N))` 명시 + 추가 안전망으로 near-invisible fill (`Color(white: 0.5, opacity: 0.001)`) 까지.
---

# SwiftUI stroke-only shape — hit-test 가 stroke 픽셀에만

## 증상

dashed border 가 있는 "+Add" 타일, empty-state CTA 카드, outlined chip — 사용자가 가운데를 탭해도 반응 없음. 점선 stroke 의 실제 그려진 선 위를 *정확히* 눌러야만 button action 발동. 짜증나는 정밀 타깃팅 강요.

```
사용자: "이 +Add 가 안 눌려요. 작아서 그런가?"
"+ 위를 눌러야만 되는듯" / "점선 사이 빈 데가 클릭이 안 됨"
```

## 왜

SwiftUI 의 hit-testing 은 기본적으로 **실제로 그려진 pixel 영역** 에만 들어옴. `Color.clear` 는 hit area 0 (Apple 의 의도 — "투명 = 없음"). `Shape.strokeBorder(...)` / `.stroke(...)` 만 적용된 shape 은 그려진 *stroke 선* 만 픽셀 존재 → 그 선 위만 hit area.

특히 `dash` 패턴 stroke (`StrokeStyle(lineWidth: 1.5, dash: [4, 4])`) 는 그려진 4pt + 빈 4pt 반복 → hit area 가 4pt 짜리 작은 토막 줄지어 있는 꼴. 사용자 손가락이 *비어 있는 4pt 사이* 에 떨어지면 무반응.

Button 의 label 이 ZStack / VStack 으로 icon + text 만 있으면 그 그림 pixel 위만 hit. label 의 의도된 *카드 영역 전체* 가 아님.

## 한 줄 fix

`.contentShape(.rect(cornerRadius: N))` 로 명시적 hit area 지정:

```swift
Button { ... } label: {
    VStack { Image(systemName: "plus"); Text("Add") }
        .frame(maxWidth: .infinity, minHeight: 110)
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                .foregroundStyle(.secondary.opacity(0.5))
        }
        .contentShape(.rect(cornerRadius: 18))   // ← 한 줄
}
.buttonStyle(.plain)
```

`contentShape` 가 hit-test 용 shape 을 명시적으로 정의 → SwiftUI 가 그 영역 전체를 button hit area 로 잡음.

## 더 안전한 fix — fill + contentShape 둘 다

`contentShape` 가 가끔 부모 layout context 에 의해 무시되는 edge case 가 있어서 (특히 LazyVGrid / scroll view 안), near-invisible fill 까지 같이 깔면 belt-and-suspenders:

```swift
.background {
    ZStack {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color(white: 0.5, opacity: 0.001))      // ← 거의 안 보이지만 hit area 살려줌
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
            .foregroundStyle(.secondary.opacity(0.5))
    }
}
.contentShape(.rect(cornerRadius: 18))
```

`Color(white: 0.5, opacity: 0.001)` 핵심 — `Color.clear` (opacity 0) 는 hit area 0, opacity 가 *어떤 양수* 라도 있으면 hit area 살아남. 0.001 은 시각적으로 완전 투명하지만 SwiftUI 한테는 "있음".

## 다른 케이스

같은 원리로 망가지는 패턴들:

```swift
// 1. Color.clear 만으로 빈 공간 만들고 onTapGesture
Color.clear
    .frame(height: 200)
    .onTapGesture { ... }    // ← 안 잡힘. 0.001 opacity 또는 .contentShape 필요

// 2. ZStack 안에 Image 만 있고 주변 padding
ZStack {
    Image(systemName: "star")
}
.padding(20)
.onTapGesture { ... }    // ← star 위만 잡힘, padding 영역 안 잡힘. .contentShape(.rect) 필요

// 3. 카드 형태인데 stroke 만
RoundedRectangle().strokeBorder()
    .onTapGesture { ... }    // ← 선 위만
```

## 흔한 함정

- **`.background` 의 fill 이 시각적으로 transparent 라고 hit area 도 없다고 가정** — 아님. 실제 alpha 가 0 이 아니면 hit area 살아 있음.
- **`Button` 의 `buttonStyle(.plain)` 이 hit area 를 label 크기로 자동 확장** 한다고 오해 — 안 함. label 의 그려진 pixel 만 hit. `.contentShape` 명시 필요.
- **dashed stroke 가 시각적으론 큰데 hit area 가 작다는 게 직관 반대** — 점선 사이가 hit-test 미스라는 게 처음엔 생각 안 남.
- **iOS 시뮬레이터에선 마우스로 좀 큰 영역 hit 되는 것처럼 보이지만 실기기 손가락 hit 은 더 까다로움** — 시뮬에서만 테스트하면 놓침.

## Cross-project

SwiftUI 의 모든 hit-test 케이스 — iOS / macOS / watchOS / visionOS / iPad / tvOS 다.

## 관련 skill

- `[[leaflet-marker-hitbox]]` — 다른 framework 의 비슷한 종류 hit-test 함정 (radius 4 이하 marker)
- `[[swiftui-cross-platform-conditional-modifiers]]` — `.contentShape` 같은 modifier 가 platform 별로 미묘하게 다를 수 있음
