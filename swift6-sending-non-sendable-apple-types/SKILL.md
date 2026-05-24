---
name: swift6-sending-non-sendable-apple-types
description: Swift 6 strict concurrency 가 Apple framework 의 non-Sendable 타입 (ActivityKit `Activity<T>`, WatchConnectivity `[String: Any]` applicationContext, Combine subjects, CoreBluetooth peripherals 등) 을 actor boundary 너머로 보낼 때 "sending 'X' risks causing data races" 에러를 낸다. 트리거 — Swift 6 strict concurrency 환경에서 `await someAppleFrameworkValue.method(...)` 또는 `Task { ... }` 안에서 nonisolated 콜백의 payload 를 MainActor 로 hop 시킬 때, "sending 'X' risks causing data races" 에러, Apple framework 타입에 Sendable conformance 가 빠진 경우. 한 줄 fix — Apple 자체 타입이면 `extension Activity: @retroactive @unchecked Sendable {}`, dictionary/payload 라면 호출 지점에 `struct Box: @unchecked Sendable { let dict: [String: Any] }` 박스로 감싸 transfer.
---

# Apple framework non-Sendable 타입을 Swift 6 에서 다루기

## 증상

```
error: sending 'current' risks causing data races
error: sending 'applicationContext' risks causing data races
error: sending 'value' may cause a race
```

전형적 시나리오:

```swift
@MainActor
final class LiveActivityManager {
    private var current: Activity<MyAttributes>?    // ActivityKit, not Sendable

    func update(...) async {
        guard let current else { return }
        await current.update(...)    // ❌ sending 'current' risks data races
    }
}

// 또는
nonisolated func session(_ session: WCSession,
                         didReceiveApplicationContext applicationContext: [String: Any]) {
    Task { @MainActor in
        self.apply(applicationContext)    // ❌ sending '[String: Any]' (Any not Sendable)
    }
}
```

## 원인

Swift 6 의 region-based isolation analyzer 가 "값이 actor boundary 를 넘는다" 고 판정하면, 그 값의 타입이 `Sendable` 인지 확인한다. Apple framework 가 일부 타입에 Sendable conformance 를 빠뜨려서 (예: `Activity<T>`, `WCSession`, `CBPeripheral`) 실제론 thread-safe 인데 컴파일러는 거부.

`[String: Any]` 는 더 명확 — `Any` 자체가 Sendable 일 수 없음.

## Fix 1 — Apple framework 의 generic 타입에 retroactive Sendable

`Activity<T>` 같은 generic struct 가 Sendable annotation 만 빠진 경우. ActivityKit 런타임은 thread-safe 함이 알려져 있음 (Apple 본인이 background context 에서 update 호출하는 sample code 가 있음). 적용:

```swift
import ActivityKit

// Swift 6 + Apple framework gap workaround.
extension Activity: @retroactive @unchecked Sendable {}
```

- `@retroactive` 는 Swift 6 의 새 keyword — 외부 모듈 (ActivityKit) 의 타입에 외부에서 conformance 추가하는 명시
- `@unchecked Sendable` 는 "Sendable 인 척 하지만 컴파일러는 안 검사" — 우리가 thread-safety 책임짐
- 다른 패키지가 같은 retroactive conformance 를 또 추가하면 충돌. 앱 메인 모듈 하나에만 두기.

이 패턴은 `Activity` 외에도:
- `WCSession` (WatchConnectivity)
- `CMMotionManager` (CoreMotion)
- `CBCentralManager` / `CBPeripheral` (CoreBluetooth)
- `MCNearbyServiceAdvertiser` (MultipeerConnectivity)
- 등 nonisolated callback 을 가진 Apple framework 타입에 자주 필요

## Fix 2 — Non-Sendable dictionary/array payload

`[String: Any]`, `[Any]`, custom `Codable` dict 등은 위 패턴이 안 통한다 (`Any` 가 Sendable 일 수 없음). 호출 지점에 박스 wrapper 사용:

```swift
nonisolated func session(_ session: WCSession,
                         didReceiveApplicationContext applicationContext: [String: Any]) {
    // 박스 패턴 — local 에서만 정의해서 다른 코드 영향 0
    struct Box: @unchecked Sendable { let dict: [String: Any] }
    let boxed = Box(dict: applicationContext)
    Task { @MainActor in
        self.apply(boxed.dict)
    }
}
```

또는 dictionary 에서 Sendable 값만 추출해서 전달:

```swift
nonisolated func session(_ session: WCSession,
                         didReceiveApplicationContext applicationContext: [String: Any]) {
    // Sendable 타입 (String, Int, Date 등) 만 추출
    let state = applicationContext["state"] as? String
    let phase = applicationContext["phase"] as? String
    let started = applicationContext["started"] as? TimeInterval

    Task { @MainActor in
        self.apply(state: state, phase: phase, started: started)
    }
}
```

추출 방법이 더 정직 (escape hatch 없음) 이지만 호출자/호출되는 메서드 signature 둘 다 바꿔야 해서 work 더 큼. 박스가 1-line fix.

## Fix 3 — Local 변수 캡쳐로 region transfer

가끔 단순히 local `let` 으로 빼면 region analyzer 가 "transferred" 로 보고 통과한다 (Sendable 자체는 아니지만 region 분리). Apple framework 타입엔 자주 안 통하지만 우선 시도:

```swift
func update(...) async {
    guard let activity = current else { return }   // local capture
    let content = ActivityContent(state: ..., staleDate: ...)
    await activity.update(content)   // 가끔 OK, 가끔 여전히 에러
}
```

→ 안 되면 Fix 1 (retroactive Sendable) 으로 폴백.

## 회피해야 할 잘못된 fix

- ❌ `nonisolated(unsafe) var current: Activity<T>?` — storage 만 nonisolated 로 해도 "sending value" 에러 자체는 그대로
- ❌ `Activity<T>` 를 actor 안에 가두기 — Apple 의 callback 들이 nonisolated 라 매번 actor hopping
- ❌ Swift 6 strict concurrency 끄기 (`SWIFT_STRICT_CONCURRENCY=minimal`) — 다른 진짜 race condition 도 같이 못 잡음
- ❌ Apple framework 타입을 자체 wrapper struct 로 감싸기 — wrapper 도 결국 비-Sendable, 책임 미루기

## `@retroactive @unchecked Sendable` 안전성 평가

이 escape hatch 가 *언제* 안전한가 — 아래 모두 해당해야:
1. **Apple framework 가 실제로 thread-safe** — WWDC 세션 / 공식 문서 / sample code 에서 background access 가 나오면 OK
2. **앱 메인 모듈에만 추가** — 같은 conformance 를 라이브러리에서 또 추가하면 link 충돌
3. **mutable state 가 isolation 으로 보호됨** — 우리 쪽 storage 는 `@MainActor` actor 안에 두기

이 셋 만족하면 안전. 안 되면 Fix 2 (extraction) 으로.

## 진단

```bash
# Swift 6 sending 에러 한꺼번에 검출
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project MyApp.xcodeproj -scheme MyApp -configuration Debug \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO \
  build 2>&1 | grep -E "sending .* risks causing data races"
```

각 에러 라인 보고 — Apple framework 타입이면 Fix 1, dict/Any payload 면 Fix 2.

## 관련 skill

- `[[swift6-appintent-static-let]]` — 같은 Swift 6 strict concurrency 패밀리지만 *static var* 케이스
- `[[macos-app-launch-diagnosis]]` — Sendable 에러로 빌드 깨졌을 때 진단 entry
