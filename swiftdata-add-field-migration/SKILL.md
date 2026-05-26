---
name: swiftdata-add-field-migration
description: SwiftData `@Model` 클래스에 새 프로퍼티를 추가할 때 lightweight migration 이 조용히 실패하는 함정. 기존 store 를 가진 사용자한테서 앱이 빈 상태로 열리거나, ModelContainer 가 fresh in-memory store 로 fallback 하거나, 최악엔 crash. 트리거 — 출시된 SwiftData 앱에 새 필드 (`var categoryRaw: String`, `var note: String`, `var lastSeenAt: Date` 등) 를 추가할 때, 시뮬레이터 reset 후엔 잘 되는데 OTA 업데이트 받은 실기기에서 데이터가 비거나 앱이 안 뜰 때, "ModelContainer fallback to in-memory" 로그가 보일 때, 사용자가 "업데이트하고 나니까 기록이 다 사라졌다" 컴플레인 할 때. 핵심 패턴 — 새 프로퍼티는 **Optional 로 선언**, `asValue` 변환 시 `?? .default` 폴백, Codable `init(from:)` 에서 `decodeIfPresent`. 세 곳 다 챙겨야 함.
---

# SwiftData 에 새 필드 추가 — 3-layer 폴백 패턴

## 언제

이미 사용자한테 출시한 SwiftData 앱에 `@Model` 클래스의 새 프로퍼티를 추가할 때. 시뮬레이터 / dev 빌드는 매번 fresh store 라 안 보이는데, 기존 store 가진 사용자한테는:

- 앱이 빈 데이터로 열림 ("기록이 다 사라졌다")
- ModelContainer init 이 실패해서 in-memory store 로 fallback (가짜 데이터)
- 최악엔 crash on launch

## 왜

SwiftData lightweight migration 은 *Optional* 신규 필드만 자동으로 처리한다. non-Optional 신규 필드는 기존 row 에 값이 없어서 어떻게 채울지 모름 — 따라서 migration 거부.

세 layer 가 다 깨질 수 있다:

1. **@Model 자체** — 새 stored property 가 non-Optional 이면 lightweight migration fail.
2. **Value type 변환** — `record.asValue` 가 그 필드를 그대로 가져다 쓰면 nil → crash, 또는 enum init 실패.
3. **Codable export/import** — 기존 사용자가 예전 JSON 백업을 import 하면, 그 JSON 엔 새 필드 키가 아예 없음 → `decode(...)` throws.

세 군데 모두 폴백을 둬야 한다.

## 한 줄 fix — 세 layer 모두

### Layer 1 — @Model record: Optional 로

```swift
@Model
final class CrazyTaskRecord {
    @Attribute(.unique) var id: UUID
    var label: String
    var colorHex: String

    /// `CyclePhase` rawValue ("sit" / "stand" / "move"). Optional 이라
    /// SwiftData lightweight migration 이 기존 row 를 nil 로 두고 통과.
    /// `asValue` 에서 nil → `.sit` 로 폴백.
    var categoryRaw: String?       // ✅ Optional — 신규 필드
    var sortOrder: Int
    var createdAt: Date

    init(... categoryRaw: String?, ...) {
        self.categoryRaw = categoryRaw
        ...
    }
}
```

`String` 처럼 default value 가 있는 타입이라도 ❌ `var categoryRaw: String = "sit"` 으로 풀려는 유혹 — Swift 컴파일은 통과하지만 SwiftData migration 은 여전히 "기존 row 에 이 컬럼이 없음" 으로 받아들이고 거부한다. **Optional 만이 정답.**

### Layer 2 — `asValue` 변환에 폴백

```swift
extension CrazyTaskRecord {
    var asValue: CrazyTask {
        CrazyTask(
            id: id,
            label: label,
            colorHex: colorHex,
            // nil 또는 알 수 없는 rawValue 둘 다 .sit 로 폴백
            category: categoryRaw.flatMap(CyclePhase.init(rawValue:)) ?? .sit,
            sortOrder: sortOrder,
            createdAt: createdAt
        )
    }
}
```

`flatMap` + `??` 콤보 — `categoryRaw` 가 nil 이면 flatMap 스킵, 값이 있어도 enum 에 없는 raw 면 `init(rawValue:)` 가 nil 반환 → 둘 다 한 줄에 처리.

### Layer 3 — Codable `init(from:)` 에 `decodeIfPresent`

```swift
public struct CrazyTask: Codable, ... {
    public var category: CyclePhase
    // ... other fields

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(UUID.self, forKey: .id)
        self.label = try c.decode(String.self, forKey: .label)
        // ... other required fields with .decode

        // 옛 JSON export 엔 category 키 자체가 없음 → .sit 폴백
        self.category = try c.decodeIfPresent(CyclePhase.self, forKey: .category) ?? .sit
    }
}
```

`init(from:)` 을 명시적으로 쓰는 순간 `encode(to:)` 의 default synthesis 는 그대로 동작 — 한쪽만 override 해도 OK.

## 흔한 함정

- ❌ **시뮬레이터에서만 테스트** — 시뮬레이터는 매번 fresh store 라 migration 안 거침. 실기기 OTA 업데이트 케이스를 못 잡음. *반드시* 한 빌드 깔고 데이터 쌓아두고, 새 필드 추가한 빌드로 덮어씌워서 테스트.
- ❌ **`@Attribute(.default(_:))` 로 default 부여** — iOS 18 / macOS 15 부터의 SwiftData 새 API 인데 동작이 일관되지 않음 (특히 enum rawValue 류). Optional 이 더 안전.
- ❌ **ModelContainer 의 fallback fresh-store 로직** — `do { try ModelContainer(...) } catch { return try ModelContainer(inMemory: true) }` 같은 코드는 데이터 손실을 감춤. fallback 전에 *왜* 실패했는지 로그라도 남겨야 디버깅 가능.
- ❌ **JSON export 의 schema versioning 안 함** — `decodeIfPresent` 로 폴백하면 단기는 OK 지만, 필드가 누적되면 결국 명시적 `version: Int` 필드를 export 에 넣어 분기 처리하는 게 깔끔.
- ❌ **새 필드 추가 후 store 파일을 지우라고 사용자한테 안내** — 출시 앱에선 절대 안 됨 (데이터 손실). 코드 수준에서 처리.

## 마이그레이션이 진짜 깨질 경우 (Optional 로도 안 될 때)

필드 *타입* 이 바뀌는 경우 (`String` → `UUID`, 또는 enum case 가 사라짐) 는 lightweight migration 으로 안 됨. 그땐 `VersionedSchema` + `SchemaMigrationPlan` 으로 manual migration 작성. iOS 17+ 기본 API.

```swift
enum CadenceSchemaV1: VersionedSchema { ... }
enum CadenceSchemaV2: VersionedSchema { ... }

enum CadenceMigrationPlan: SchemaMigrationPlan {
    static var schemas: [VersionedSchema.Type] { [CadenceSchemaV1.self, CadenceSchemaV2.self] }
    static var stages: [MigrationStage] { [migrateV1toV2] }
    static let migrateV1toV2 = MigrationStage.custom(
        fromVersion: CadenceSchemaV1.self,
        toVersion: CadenceSchemaV2.self,
        willMigrate: { context in /* read old rows */ },
        didMigrate: { context in /* fill new fields */ }
    )
}
```

신규 필드 추가 정도면 이 정도까지 안 가도 됨 — 위 3-layer 패턴으로 충분.

## Cross-project

SwiftData 쓰는 어느 앱이든 적용. 특히 출시 후 데이터 형태가 진화하는 앱 (timer, journal, habit tracker, notes, 가계부 등) 에서 매번 부딪힘. Core Data 의 lightweight migration 도 비슷한 함정 — Optional 신규 필드 + default value 패턴은 동일.

## 관련 skill

- `[[swiftui-version-counter-store-bridge]]` — store mutation 후 UI refresh 안 되는 별개 함정 (SwiftData wrapper store 일 때 빈번)
