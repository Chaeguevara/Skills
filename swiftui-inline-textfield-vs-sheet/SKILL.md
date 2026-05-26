---
name: swiftui-inline-textfield-vs-sheet
description: 짧은 단일 값 (vision statement, 한 줄 라벨, 짧은 이름, 한 줄 메모) 캡처할 때 sheet / popover 띄우지 말고 그 자리에서 inline `TextField` + `@FocusState` 가 정답. 사용자한테 surface 하나 덜 보이고 키 하나로 끝남. 트리거 — SwiftUI 에 짧은 user-editable 텍스트 필드 추가 요청, 기존 프로젝트에 `SessionNotesPanel` 같은 sheet/popover 노트 패턴이 있어서 본능적으로 그 패턴을 적용하려 할 때, 사용자가 "창 띄우지 말고 그냥 거기다 써" / "그 위에 쓰면 될 거 같은데" / "한 surface 에서 끝내자" 같은 피드백 줄 때. 핵심 패턴 — capsule background + `TextField(placeholder, text: $binding)` + `@FocusState` + `.onTapGesture { focused = true }` 로 배경 영역 클릭도 focus + `.submitLabel(.done)` + `.onSubmit { focused = false }` + 포커스 상태 따라 border opacity / width 살짝 변화 (native focus ring 같은 affordance).
---

# 짧은 값 캡처는 sheet 띄우지 말고 inline TextField

## 증상 / 안티패턴

프로젝트에 이미 노트/메모 캡처용 sheet 가 있음 (`SessionNotesPanel` 같은 게 sheet/popover 로 떠서 multi-line TextEditor 보여줌). 새로 "한 줄 vision statement" / "짧은 한 줄 라벨" 같은 단일 값 필드를 추가하려고 함. 본능적으로 같은 sheet/popover 패턴 따라감:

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
            ...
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

문제:
- 사용자가 한 줄 적으려고 sheet 하나 띄우고 → 키보드 올라오고 → 적고 → Done 누르고 → sheet 내려감. 4단계.
- 한 줄짜리에 `presentationDetents([.medium, .large])` 는 과한 chrome.
- 플랫폼별 분기 (iOS sheet vs macOS popover) 가 두 배 코드.
- 그 사이 사용자는 timer 화면을 못 봄 (sheet/popover 가 위에 떠 있어서).

## 진짜 원인

Sheet / popover 는 *컨텐츠가 main view 와 conceptually 분리* 될 때 가치 있음 (예: 긴 multi-line 노트, 여러 필드 form, 모달 결정). 한 줄짜리 값은 main view 의 *일부* 처럼 다뤄도 됨 — 따로 띄울 이유 없음.

사용자가 "그 위에 쓰면 될 거 같은데" 라고 말한 순간 이 깨달음 옴.

## 한 줄 fix: capsule + inline TextField + FocusState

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

핵심 디테일:
- `textFieldStyle(.plain)` — `.roundedBorder` 의 native chrome 빼고 capsule 안에 자연스럽게.
- `@FocusState` — 포커스 상태 직접 제어. SwiftUI 표준 API.
- `.submitLabel(.done)` — iOS 키보드 Return 키 라벨이 "Done" 으로 표시.
- `.onSubmit { focused = false }` — Return 누르면 포커스 빠짐 → IME 닫힘.
- Border opacity / lineWidth 가 focused 따라 0.18 → 0.45, 0.5 → 1.2 로 변함 — macOS native focus ring 같은 미세한 affordance, 사용자한테 "지금 편집 중" 신호.
- `.onTapGesture` 가 capsule 전체 영역에서 focus forward — TextField 의 native hit area (텍스트 영역만) 보다 넓음. 아이콘 누른 것도 focus 가게.

## TextField + Binding 직접 모델에 — 매 키스트로크 persist

```swift
@Bindable var model: CadenceAppModel
// model.vision 은 @Observable + didSet 으로 ConfigurationStore 에 mirror.

TextField(..., text: $model.vision)  // 매 키스트로크 → didSet → UserDefaults write.
```

UserDefaults write 는 in-memory buffered 라 매번 써도 부담 없음. 사용자가 reschedule 안 해도 자동 저장됨. "Done" 버튼이 굳이 필요 없는 이유 — 이미 저장됐음.

## 언제 sheet / popover 가 여전히 맞나

이 스킬은 *짧은 단일 값* 한정. 다음 케이스는 sheet/popover 가 여전히 정답:

- **Multi-line note** — 줄바꿈 필요, 200+ chars. `TextField(axis: .vertical)` + `lineLimit(3...8)` 도 inline 가능하지만 화면 점유율 큼.
- **여러 필드 form** — Name + Email + Avatar + ... → 별도 화면.
- **모달 결정** — Delete confirm, picker (color/symbol).
- **Reference content** — 사용자가 다른 view 내용 보면서 결정해야 하는 거.

판단 기준: "값 하나 적고 끝나나?" Yes → inline. No → sheet.

## 변형: 멀티라인 + 자동 확장

긴 글 가능성도 약간 열어두고 싶으면 `axis: .vertical` + `lineLimit`:

```swift
TextField("Set your vision", text: $model.vision, axis: .vertical)
    .lineLimit(1...4)  // 1줄 시작, 4줄까지 자동 확장
```

단점: macOS 에서 Return 이 *commit* 으로 동작 (줄바꿈 안 됨, `[[swiftui-texteditor-vs-textfield-macos]]` 참조). 한 줄 + 가끔 길게 정도면 OK.

## 적용 체크리스트

- [ ] 추가하려는 필드가 *한 줄짜리 단일 값* 인가? (vision, label, title, 짧은 메모)
- [ ] 사용자가 그 값을 *자주 본다* — main view 의 일부로 항상 보임
- [ ] 사용자가 *가끔 수정* — 자주 수정 안 함
- [ ] 한 줄로 표현 가능 (multi-line 강하게 필요 없음)
- [ ] main view 와 conceptually 분리 안 됨 (modal 결정 아님)

위 다 yes → inline. 하나라도 no → sheet 또는 다른 패턴 검토.

## 관련 스킬

- `[[swiftui-texteditor-vs-textfield-macos]]` — macOS 에서 TextField axis:.vertical 함정 (Return 이 줄바꿈 안 됨)
- `[[design-feedback-checkpoint]]` — UI 변경 제안 + 사용자 의견 요청 페어 — "사용자가 '그 위에 쓰면 된다' 라고 했을 때 sheet 그대로 두지 말기"
