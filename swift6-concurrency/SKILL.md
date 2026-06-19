---
name: swift6-concurrency
description: Swift 6 strict concurrency (`SWIFT_STRICT_CONCURRENCY=complete`) 가 Apple 코드에 내는 두 가지 컴파일 에러를 증상별로 진단하고 맞는 fix shard 로 라우팅한다 — Swift 6 strict-concurrency build errors. (1) `AppIntent` / `LiveActivityIntent` / `WidgetConfigurationIntent` 의 `static var title` / `static var description` / `static var openAppWhenRun` 등에서 "Static property is not concurrency-safe because it is nonisolated global shared mutable state" — 한 줄 fix `static var` → `static let` 일괄 변환 → appintent-static-let. (2) Apple framework 의 non-Sendable 타입 (ActivityKit `Activity<T>`, WatchConnectivity `[String Any]` applicationContext, Combine subject, CoreBluetooth `CBPeripheral` 등) 을 actor boundary 너머로 보낼 때 "sending 'X' risks causing data races" — Apple 자체 타입이면 `extension Activity: @retroactive @unchecked Sendable {}`, dictionary/payload 면 호출 지점 `struct Box: @unchecked Sendable` 박스 → sending-non-sendable. 트리거 — "is not concurrency-safe because it is nonisolated global shared mutable state", "sending 'X' risks causing data races", `static var title: LocalizedStringResource`, `@retroactive`, `@unchecked Sendable`, ActivityKit, WatchConnectivity, SWIFT_STRICT_CONCURRENCY.
argument-hint: [symptom or path/scheme]
allowed-tools: Read, Glob, Grep, Bash, Edit
---

# swift6-concurrency — strict-concurrency build errors

Swift 6 `SWIFT_STRICT_CONCURRENCY=complete` rejects two common Apple-code patterns. Route by the
exact error string; apply from the shard. Fix from the shards, not memory.

## Trigger

- `static var` on an intent's metadata → **"Static property '…' is not concurrency-safe because it is nonisolated global shared mutable state"** (켠 프로젝트에서 AppIntent / LiveActivityIntent / WidgetIntent 작성 시).
- a value crossing an actor boundary → **"sending 'X' risks causing data races"** (`await appleValue.method(...)`, `Task { @MainActor in … }` 안에서 nonisolated 콜백 payload hop).

## Diagnose first

Run `assets/swift6_doctor.sh` to surface both classes at once:
- `swift6_doctor.sh intents <path>` — grep intent files for the `static var` metadata pattern.
- `swift6_doctor.sh sending <scheme>` — build and grep for `sending … risks causing data races` (or just prints the rule with no scheme).

## Route

| symptom | fix | shard |
|---|---|---|
| `static var title/description/openAppWhenRun/parameterSummary` on AppIntent/LiveActivityIntent/WidgetConfigurationIntent → "not concurrency-safe … nonisolated global shared mutable state" | `static var` → `static let` (declaration site; protocol `var` requirement satisfied by `let`) | `references/appintent-static-let.md` |
| "sending 'X' risks causing data races" on `Activity<T>` / `[String: Any]` / `WCSession` / `CBPeripheral` etc. | Apple type → `@retroactive @unchecked Sendable`; `Any`-payload → `Box`/extract | `references/sending-non-sendable.md` |

## Notes

- Both are the SAME root: strict concurrency treats `static var` as nonisolated global mutable state, and the region analyzer demands `Sendable` for values crossing isolation. The fixes are honest (`let` for truly-immutable metadata; `@unchecked Sendable` only where Apple's type is in fact thread-safe — see the shard's 3-check).
- Don't disable strict concurrency (`=minimal`) to dodge either — it hides real data races too.
- Build entry when these break the build: `../macos-native/references/app-launch-diagnosis.md`.
