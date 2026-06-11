---
name: swiftui-inline-textfield-vs-sheet
description: 짧은 단일 값 (vision statement, 한 줄 라벨, 짧은 이름, 한 줄 메모) 캡처할 때 sheet / popover 띄우지 말고 그 자리에서 inline `TextField` + `@FocusState` 가 정답. 사용자한테 surface 하나 덜 보이고 키 하나로 끝남. 트리거 — SwiftUI 에 짧은 user-editable 텍스트 필드 추가 요청, 기존 프로젝트에 `SessionNotesPanel` 같은 sheet/popover 노트 패턴이 있어서 본능적으로 그 패턴을 적용하려 할 때, 사용자가 "창 띄우지 말고 그냥 거기다 써" / "그 위에 쓰면 될 거 같은데" / "한 surface 에서 끝내자" 같은 피드백 줄 때. 핵심 패턴 — capsule background + `TextField(placeholder, text: $binding)` + `@FocusState` + `.onTapGesture { focused = true }` 로 배경 영역 클릭도 focus + `.submitLabel(.done)` + `.onSubmit { focused = false }` + 포커스 상태 따라 border opacity / width 살짝 변화 (native focus ring 같은 affordance).
---

# 짧은 값 캡처는 sheet 띄우지 말고 inline TextField

## Trigger

- SwiftUI 에 짧은 user-editable 텍스트 필드 추가 요청 (vision statement / 한 줄 라벨 / 짧은 이름 / 한 줄 메모)
- 기존 프로젝트에 `SessionNotesPanel` 같은 sheet/popover 노트 패턴 (sheet/popover 로 떠서 multi-line TextEditor) 이 있어서 본능적으로 같은 패턴을 따라가려 할 때
- 사용자 피드백: "창 띄우지 말고 그냥 거기다 써" / "그 위에 쓰면 될 거 같은데" / "한 surface 에서 끝내자"

## Steps

1. **적용 체크리스트** — 아래 5개 전부 yes 면 inline, 하나라도 no 면 sheet 또는 다른 패턴 (Notes 의 "sheet 가 맞는 케이스" 참조):
   - [ ] 추가하려는 필드가 *한 줄짜리 단일 값* 인가? (vision, label, title, 짧은 메모)
   - [ ] 사용자가 그 값을 *자주 본다* — main view 의 일부로 항상 보임
   - [ ] 사용자가 *가끔 수정* — 자주 수정 안 함
   - [ ] 한 줄로 표현 가능 (multi-line 강하게 필요 없음)
   - [ ] main view 와 conceptually 분리 안 됨 (modal 결정 아님)

2. **capsule + inline TextField + FocusState 구현**:

```swift
@FocusState private var visionFocused: Bool

private var visionBanner: some View {
    HStack(spacing: 12) {
        Image(systemName: "scope")
            .font(.title3.weight(.semibold))
            .foregroundStyle(.indigo)
        TextField("Set your vision", text: $model.vision)
            .textFieldStyle(.plain)
            .font(.body.weight(.semibold))
            .focused($visionFocused)
            .submitLabel(.done)
            .onSubmit { visionFocused = false }
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background { Capsule().fill(.thinMaterial) }
    .overlay {
        Capsule().strokeBorder(
            Color.indigo.opacity(visionFocused ? 0.45 : 0.18),
            lineWidth: visionFocused ? 1.2 : 0.5
        )
    }
    .contentShape(Capsule())
    // 아이콘 / capsule 가장자리 (TextField 자체 hit area 바깥) 탭해도
    // 포커스 들어가게 — 전체 banner 가 editable 처럼 느껴짐.
    .onTapGesture {
        if !visionFocused { visionFocused = true }
    }
}
```

   각 줄의 이유:
   - `textFieldStyle(.plain)` — `.roundedBorder` 의 native chrome 빼고 capsule 안에 자연스럽게.
   - `@FocusState` — 포커스 상태 직접 제어. SwiftUI 표준 API.
   - `.submitLabel(.done)` — iOS 키보드 Return 키 라벨이 "Done" 으로 표시.
   - `.onSubmit { focused = false }` — Return 누르면 포커스 빠짐 → IME 닫힘.
   - Border opacity / lineWidth 가 focused 따라 0.18 → 0.45, 0.5 → 1.2 로 변함 — macOS native focus ring 같은 미세한 affordance, 사용자한테 "지금 편집 중" 신호.
   - `.onTapGesture` 가 capsule 전체 영역에서 focus forward — TextField 의 native hit area (텍스트 영역만) 보다 넓음. 아이콘 누른 것도 focus 가게.

3. **Binding 은 직접 모델에** — 매 키스트로크 persist:

```swift
@Bindable var model: CadenceAppModel
// model.vision 은 @Observable + didSet 으로 ConfigurationStore 에 mirror.

TextField(..., text: $model.vision)  // 매 키스트로크 → didSet → UserDefaults write.
```

   UserDefaults write 는 in-memory buffered 라 매번 써도 부담 없음. 사용자가 reschedule 안 해도 자동 저장됨. "Done" 버튼이 굳이 필요 없는 이유 — 이미 저장됐음.

4. **(변형, 선택) 긴 글 가능성도 약간 열어두고 싶으면** `axis: .vertical` + `lineLimit`:

```swift
TextField("Set your vision", text: $model.vision, axis: .vertical)
    .lineLimit(1...4)  // 1줄 시작, 4줄까지 자동 확장
```

   단점: macOS 에서 Return 이 *commit* 으로 동작 (줄바꿈 안 됨, `[[swiftui-texteditor-vs-textfield-macos]]` 참조). 한 줄 + 가끔 길게 정도면 OK.

## Expected result

- 값이 main view 그 자리에서 바로 편집됨 — surface 하나 덜 보이고 키 하나로 끝남 (sheet 의 "sheet 띄우고 → 키보드 올라오고 → 적고 → Done 누르고 → sheet 내려감" 4단계 없음)
- capsule 어디를 탭해도 (아이콘 포함) 포커스 진입
- Return 누르면 포커스 해제 + IME 닫힘
- 포커스 시 border 가 0.18→0.45 / 0.5→1.2 로 변해 "편집 중" 표시
- 매 키스트로크 자동 저장 — 별도 Done/Save 버튼 없음

## Failure table

| Symptom | Cause | Fix |
|---|---|---|
| 한 줄 적는 데 sheet 4단계 + 그 사이 timer 화면 못 봄 (sheet/popover 가 위에 떠 있어서) | sheet/popover 는 *컨텐츠가 main view 와 conceptually 분리* 될 때 가치 — 한 줄짜리 값은 main view 의 일부 | step 2 inline 패턴으로 교체 |
| 아이콘 / capsule 가장자리 탭해도 포커스 안 들어감 | TextField 의 native hit area 는 텍스트 영역만 | `.contentShape(Capsule())` + `.onTapGesture { focused = true }` |
| iOS sheet vs macOS popover 분기로 코드 두 배 | 플랫폼별 presentation 패턴 차이 | inline TextField 는 분기 자체가 불필요 |
| macOS 에서 Return 이 줄바꿈 안 됨 (`axis: .vertical` 사용 시) | macOS 의 Return 은 commit 동작 | `[[swiftui-texteditor-vs-textfield-macos]]` 참조 |

## Don't

- ❌ 한 줄짜리 값에 sheet/popover 안티패턴 적용 — 아래 형태가 보이면 멈추기:

```swift
@State private var visionEditorPresented = false

Button { visionEditorPresented = true } label: {
    HStack {
        Text(model.vision.isEmpty ? "Set your vision" : model.vision)
        Spacer()
        Image(systemName: "pencil")
    }
    .padding(...)
    .background { Capsule().fill(.thinMaterial) }
}
.sheet(isPresented: $visionEditorPresented) {
    NavigationStack {
        TextField("Vision", text: $model.vision)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { visionEditorPresented = false }
            }
        }
    }
    .presentationDetents([.medium, .large])
}
#if os(macOS)
.popover(isPresented: $visionEditorPresented) { ... }
#endif
```

- ❌ 한 줄짜리에 `presentationDetents([.medium, .large])` — 과한 chrome.
- ❌ Done/Save 버튼 추가 — 매 키스트로크 저장이라 이미 저장됨.
- ❌ 사용자가 "그 위에 쓰면 된다" 라고 했는데 sheet 그대로 두기 — 그 말이 나온 순간이 깨달음 (`[[design-feedback-checkpoint]]`).

## Notes

- **sheet / popover 가 여전히 맞는 케이스** (이 스킬은 *짧은 단일 값* 한정):
  - **Multi-line note** — 줄바꿈 필요, 200+ chars. `TextField(axis: .vertical)` + `lineLimit(3...8)` 도 inline 가능하지만 화면 점유율 큼.
  - **여러 필드 form** — Name + Email + Avatar + ... → 별도 화면.
  - **모달 결정** — Delete confirm, picker (color/symbol).
  - **Reference content** — 사용자가 다른 view 내용 보면서 결정해야 하는 거.
  - 판단 기준: "값 하나 적고 끝나나?" Yes → inline. No → sheet.
- 관련 스킬:
  - `[[swiftui-texteditor-vs-textfield-macos]]` — macOS 에서 TextField axis:.vertical 함정 (Return 이 줄바꿈 안 됨)
  - `[[design-feedback-checkpoint]]` — UI 변경 제안 + 사용자 의견 요청 페어 — "사용자가 '그 위에 쓰면 된다' 라고 했을 때 sheet 그대로 두지 말기"
