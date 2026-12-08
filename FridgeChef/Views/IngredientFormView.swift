//
//  IngredientFormView.swift
//  FridgeChef
//
//  Created by 이성욱 on 12/8/26.
//

import SwiftUI

// 재료 추가·수정 공용 입력 시트
// editing이 nil이면 "추가", 값이 있으면 그 재료를 "수정"

struct IngredientFormView: View {
    let editing: Ingredient?                                // nil = 추가, 값 = 수정할 재료

    @Environment(IngredientStore.self) private var store
    @Environment(\.dismiss) private var dismiss             // 이 시트를 닫는 기능
    // \.로 시작하는 것은 SwiftUI가 기본으로 제공하는 environment 값

    @State private var name = ""
    @State private var weightText = ""                      // TextField는 문자열만 다루므로 문자열로 받고 저장할 때 숫자로 변환
    @State private var countText = ""
    @State private var isSaving = false                     // 저장 중 (중복 저장 방지)
    @State private var formError: String?                   // 저장 실패 문구 (시트 안에 표시)

    var body: some View {
        NavigationStack {                                   // 시트는 별도 화면이라 자기 스택이 필요 (상단 취소/저장 버튼용)
            Form {
                Section("재료 이름") {
                    TextField("예: 대파", text: $name)        // $name: 입력할 때마다 name을 직접 바꿈 (Binding)
                }

                Section {
                    TextField("무게 (g)", text: $weightText)
                        .keyboardType(.decimalPad)          // 소수점 있는 숫자 키패드
                    TextField("개수", text: $countText)
                        .keyboardType(.numberPad)           // 정수 키패드
                } header: {
                    Text("양 (선택)")
                } footer: {
                    Text("무게나 개수 중 아는 것만 입력해도 돼요")
                }

                if let formError {                          // 저장에 실패했을 때만 표시
                    Section {
                        Text(formError)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(editing == nil ? "재료 추가" : "재료 수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {       // 왼쪽 위 (취소 자리)
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {       // 오른쪽 위 (확인 자리)
                    Button("저장") {
                        Task { await save() }
                    }
                    .disabled(!canSave || isSaving)
                }
            }
            .onAppear {                                     // 수정이면 기존 값으로 입력 칸 채우기
                if let editing {
                    name = editing.name
                    weightText = editing.weight.map { $0.formatted(.number.grouping(.never)) } ?? ""
                    countText = editing.count.map { String($0) } ?? ""
                }
            }
        }
    }

    // MARK: - 입력값 검사·변환
    // 문자열로 받은 weightText와 countText를 실수와 정수로 변환
    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespaces)           // 앞뒤 공백 제거 (DB 트리거도 하지만 빈 이름 검사를 위해 앱에서도)
    }
    private var weight: Double? { Double(weightText) }      // "" 또는 숫자가 아니면 nil
    private var count: Int? { Int(countText) }

    // 저장 가능 조건: 이름 필수, 무게·개수는 비어 있거나 0보다 큰 숫자
    private var canSave: Bool {
        !trimmedName.isEmpty
        && (weightText.isEmpty || (weight.map { $0 > 0 } ?? false))
        && (countText.isEmpty || (count.map { $0 > 0 } ?? false))
    }

    // MARK: - 저장

    private func save() async {
        isSaving = true
        defer { isSaving = false }

        let input = IngredientInput(name: trimmedName, weight: weight, count: count)
        let success: Bool
        if let editing {
            success = await store.update(editing, with: input)     // 수정
        } else {
            success = await store.add(input)                       // 추가
        }

        if success {
            dismiss()                                               // 성공: 시트 닫기
        } else {
            formError = store.errorMessage                          // 실패: 시트 안에 문구 표시 (입력값 유지)
            store.errorMessage = nil                                // 목록 화면 알림창이 겹쳐 뜨지 않게 지움
        }
    }
}

#Preview {
    IngredientFormView(editing: nil)
        .environment(IngredientStore())
}
