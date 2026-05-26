---
name: apple-watchos-target-exclude-shared-views
description: Cross-platform Apple 앱 (iOS + macOS + watchOS) 에서 watchOS 가 큰 iOS/Mac shared view 들을 *기능적으로 안 쓰는데* `App/Shared` path-level 포함 때문에 *컴파일* 되면서 `.fileImporter` / `.popover` / `.pickerStyle(.segmented)` / `.formStyle(.grouped)` / `.keyboardShortcut` / `.presentationDetents` / `NavigationSplitView` 등 watchOS-unavailable modifier 가 끝없이 빌드 깨뜨림. 트리거 — watchOS 빌드가 modifier-unavailable 에러 cluster 로 깨지고, 사용자가 하나 잡으면 또 다른 modifier 가 보고됨 ("popover 안 되네, 이번엔 segmented, 다음엔 fileImporter..."), 두더지 잡기 패턴 인식 시. 진짜 fix — per-modifier `#if !os(watchOS)` 가드 sweep 보다, xcodegen `Project.yml` 의 watchOS 타겟에 `sources: - path: App/Shared excludes: [Views/StatsView.swift, Views/SettingsView.swift, ...]` 로 watchOS 가 안 쓰는 큰 view 를 *원천 제외*. WatchRootView 가 실제 사용하는 view 만 포함 (보통 PhaseRingView 같은 작은 컴포넌트 1-2개). Apple watchOS HIG 도 "focused companion, not a port" — 큰 iOS view 끌고 오면 안 되는 게 정상.
---

# watchOS 빌드 modifier-unavailable cluster — target-level exclude 가 정답

## 증상

watchOS 빌드 시 shared SwiftUI 파일에서 modifier-unavailable 에러 cluster:
```
SettingsView.swift:204: 'fileImporter(...)' is unavailable in watchOS
StatsView.swift:48: 'segmented' is unavailable in watchOS
AchievementsView.swift:29: 'popover(...)' is unavailable in watchOS
MovementDeck.swift:95: 'keyboardShortcut(...)' is unavailable in watchOS
SettingsView.swift:244: 'formStyle(.grouped)' is unavailable in watchOS
... (계속)
```

사용자가 하나씩 보고 → 가드 → 빌드 → 또 다른 에러 → 무한 반복.

## 안티패턴: per-modifier `#if` 가드 sweep

흔히 처음 시도:
```swift
#if !os(watchOS)
.fileImporter(...)
#endif

#if !os(watchOS)
.popover(...)
#endif

#if os(watchOS)
.sheet(item:)  // fallback
#else
.popover(item:)
#endif
```

문제:
- 새 iOS/macOS UI 추가할 때마다 watchOS 가드도 챙겨야 함
- 가드 빠뜨리면 watchOS 빌드 깨짐 (CI 안 잡으면 발견 늦음)
- 해당 view 가 watchOS *기능적으로 안 쓰임* 인데 가드 코드 추가가 *진짜 가치* 가 0
- 코드 보기 안 좋음

## 진짜 원인

```
Cadence-watchOS target sources:
  - App/watchOS/  (small watch-specific views)
  - App/Shared/   ← path-level 포함
    └── Views/
        ├── PhaseRingView.swift       ← WatchTimerView 가 씀
        ├── TimerControlsView.swift   ← WatchTimerView 가 씀
        ├── StatsView.swift           ← iOS/Mac 전용 큰 view, watchOS 안 씀
        ├── SettingsView.swift        ← 같음
        ├── CrazyHomeView.swift       ← 같음
        ├── TimerHomeView.swift       ← 같음
        ├── DayDetailView.swift       ← 같음
        └── (18개)                    ← 모두 컴파일됨
```

WatchRootView 는 위 18개 view 를 *호출조차 안 함*. 그런데 `App/Shared` path 가 통째로 watchOS 타겟에 들어가니 *컴파일* 됨 → modifier-unavailable cluster.

## Fix: Project.yml target-level excludes

xcodegen `Project.yml`:
```yaml
Cadence-watchOS:
  type: application
  platform: watchOS
  deploymentTarget: "10.0"
  sources:
    - path: App/watchOS
    - path: App/Shared
      excludes:
        - "Views/StatsView.swift"
        - "Views/SettingsView.swift"
        - "Views/CrazyHomeView.swift"
        - "Views/TimerHomeView.swift"
        - "Views/DayDetailView.swift"
        - "Views/CrazyTaskEditorSheet.swift"
        - "Views/CrazyHeatmapView.swift"
        - "Views/AchievementsView.swift"
        - "Views/SessionNotesPanel.swift"
        - "Views/MovementDeck.swift"
        - "Views/MovementCard.swift"
        - "Views/OnboardingView.swift"
        - "Views/WeeklyCalendarView.swift"
        - "Views/AboutScienceView.swift"
        - "Views/ActivityRingsView.swift"
        - "Views/PrivacyPolicyView.swift"
        - "Views/AppIconPlaceholder.swift"
        - "Views/CrazyTileView.swift"
    - path: Resources
```

`xcodegen generate` 후 watchOS 타겟의 Sources build phase 에 위 파일들 안 들어감 → 컴파일 안 됨 → modifier-unavailable 에러 0.

## 어떤 view 를 exclude 할지 결정

WatchRootView (또는 watch app entry) 가 *실제로 인스턴스화* 하는 view 만 포함, 나머지 다 exclude.

```bash
# WatchRootView 의 의존성 보기
grep -E "[A-Z][a-zA-Z]+View" App/watchOS/CadenceWatchApp.swift
```

타고 들어가서 transitive dependency 도 포함. 보통 watchOS app 은 2-3개 view 만 씀.

## Verification

xcodegen 후 pbxproj 파싱으로 확인:
```python
import re
content = open('YourProject.xcodeproj/project.pbxproj').read()
# Cadence-watchOS native target → buildPhases → Sources → files
# View-ish 파일 PhaseRingView + TimerControlsView 만 있는지 확인
```

또는 단순히 `xcodebuild -target Cadence-watchOS -showBuildSettings` 로 SOURCES list 확인.

## 기존 `#if !os(watchOS)` 가드는 어떻게?

- **유지** 권장. 해당 파일이 watchOS 에서 컴파일 안 되니 효과는 0 이지만:
  1. 누가 watchOS 에 그 view 를 다시 포함하려 하면 자동 동작
  2. 의도 명시 (이 modifier 는 watch 에서 안 됨)
  3. 정보 손실 없음, 코드 한 줄 추가일 뿐

## 원칙: focused companion, not a port

Apple watchOS HIG:
> "An Apple Watch app should be a focused, glanceable companion — not a port of your iOS app."

큰 iOS layout view 를 watchOS 에 끌고 오면 안 되는 게 *정상*. Target-level exclude 는 그 원칙의 *technical 강제* 형태.

## 적용 체크리스트

- [ ] watchOS 빌드가 modifier-unavailable 에러 *cluster* 로 깨지나? (단발 에러면 그냥 #if 가드)
- [ ] 사용자가 한 번에 하나씩 보고하나? (두더지 잡기 패턴 인식)
- [ ] 해당 view 가 watch app entry 에서 *호출되나?* (안 되면 exclude 가 정답)
- [ ] Project.yml 의 watchOS target sources 가 path-level `App/Shared` 통째인가?
- [ ] xcodegen 사용 중인가? (사용 안 하면 Xcode target membership UI 에서 동일 효과)

## 비-xcodegen 프로젝트

수동 Xcode 사용 시: 각 view 파일 → File Inspector → Target Membership → Cadence-watchOS 체크 해제.

## Related

- `swiftui-cross-platform-conditional-modifiers` — 단발 `#if` 가드 패턴 (이 스킬은 그 대안)
- `xcodegen-share-files-widget-extension` — 같은 Project.yml 패턴, widget 쪽 *include* 만 하는 반대 케이스
