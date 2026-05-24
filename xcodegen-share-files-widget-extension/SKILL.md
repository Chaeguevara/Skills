---
name: xcodegen-share-files-widget-extension
description: iOS Widget extension (또는 다른 app extension) 이 메인 앱의 `App/Shared/` 코드를 못 본다 — "cannot find 'XYZ' in scope". xcodegen `Project.yml` 에서 extension 타겟의 `sources` 에 그 파일을 명시적으로 추가하면 양쪽 타겟에 컴파일된다. 트리거 — iOS WidgetKit / LiveActivity extension 코드에서 메인 앱의 type 참조 시, "cannot find 'XYZ' in scope" 가 extension 타겟 빌드에서만 나올 때, `LiveActivityIntent` / `WidgetConfigurationIntent` 가 메인 앱의 `IntentEngineBridge.shared` 같은 싱글톤 참조 시, xcodegen 으로 프로젝트 관리할 때. 한 줄 fix — `Project.yml` 의 extension 타겟 `sources` 아래 `- path: App/Shared/SharedThing.swift     # shared with widget` 추가하고 `xcodegen generate`.
---

# Widget extension 이 메인 앱 타입을 못 보는 이유 + 해결

## 증상

```
/Users/.../App/iOSWidget/LiveActivityIntents.swift:16:32:
  error: cannot find 'IntentEngineBridge' in scope
```

- `IntentEngineBridge` 는 `App/Shared/CadenceAppIntents.swift` 에 정의돼 있음
- 메인 앱 (Cadence-iOS) 타겟은 빌드 통과
- Widget extension (CadenceWidgets) 타겟이 빌드 실패
- VS Code / Xcode 자동완성은 동작 (LSP 가 전체 파일 인덱싱)

## 원인

xcodegen `Project.yml` 의 두 타겟이 다른 sources 집합:

```yaml
targets:
  Cadence-iOS:
    sources:
      - path: App/iOS
      - path: App/Shared        # ← 메인 앱은 Shared 전체 포함
      # ...

  CadenceWidgets:
    type: app-extension
    sources:
      - path: App/iOSWidget     # ← Widget 은 자기 폴더만
```

Widget 타겟은 `App/Shared` 를 안 보니까 거기 정의된 `IntentEngineBridge` / `StartCadenceIntent` 등 타입을 못 찾는다.

## Fix

방법 1 — 개별 파일을 extension 타겟에 추가 (권장, 의존성 최소):

```yaml
  CadenceWidgets:
    type: app-extension
    sources:
      - path: App/iOSWidget
      - path: App/Shared/IntentEngineBridge.swift   # shared with iOS app
      - path: App/Shared/CadenceAppIntents.swift    # shared with iOS app (widget references StartCadenceIntent)
```

방법 2 — Swift Package 로 추출 (대규모, 다중 타겟이 공통 사용):

```yaml
packages:
  CadenceCore:
    path: Packages/CadenceCore

targets:
  Cadence-iOS:
    dependencies:
      - package: CadenceCore
  CadenceWidgets:
    dependencies:
      - package: CadenceCore
```

작은 코드 (singleton bridge, attribute struct) 는 방법 1, 큰 도메인 로직은 방법 2.

## 실행

```bash
xcodegen generate
# Xcode 가 열려있으면 Cmd+Shift+K (clean) 후 Cmd+B 로 빌드
```

## 패턴 — "shared with widget" 코멘트

기존 코드베이스에 이런 패턴이 이미 있는지 grep:

```bash
grep -n "shared with widget\|# shared" Project.yml
```

있으면 동일 컨벤션 따르기. 없으면 다음처럼 코멘트 달기 (다음 작업자가 헷갈리지 않게):

```yaml
- path: App/Shared/SharedThing.swift     # shared with widget
```

## 회피해야 할 잘못된 fix

- ❌ Widget 안에 `IntentEngineBridge` 중복 정의 — 두 타겟에 다른 인스턴스 → 메인 앱이 set 한 값을 widget extension 이 못 봄 (extension 은 별도 프로세스라 메모리 공유 안 됨)
- ❌ Project.yml 의 `Cadence-iOS.sources` 에서 `App/Shared` 빼고 `App/Shared/*` glob 으로 — 의도 불분명, 다른 사람이 보면 의문
- ❌ Widget 의 `LiveActivityIntent.perform()` 안에서만 메인 앱 타입 참조한다는 이유로 `#if canImport(...)` guard — 컴파일 시점 분기는 type resolution 단계 뒤라서 해결 안 됨
- ❌ Xcode UI 에서 직접 "Add Files" — xcodegen 으로 관리하는 프로젝트에선 매번 generate 시 날아감

## 같이 발생하는 에러

`IntentEngineBridge` 만 해결하면 다음 에러로 넘어가는 경우 많음:
- `cannot find 'StartCadenceIntent' in scope` → `CadenceAppIntents.swift` 도 추가
- `cannot find 'CadenceActivityAttributes' in scope` → `App/iOSWidget/CadenceActivityAttributes.swift` 를 `Cadence-iOS.sources` 에도 추가 (역방향 공유)

## 관련 skill

- `[[swift6-appintent-static-let]]` — 같은 widget extension 파일에서 동시에 발생하는 Swift 6 concurrency 에러
