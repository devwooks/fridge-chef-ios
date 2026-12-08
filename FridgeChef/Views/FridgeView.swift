//
//  FridgeView.swift
//  FridgeChef
//
//  Created by 이성욱 on 11/25/26.
//

import SwiftUI

// 재료 관리 화면: 내 냉장고 재료 목록 + 추가(+ 버튼) + 수정(줄 누르기) + 삭제(밀기) + 새로고침(당기기)
// 데이터와 동작은 IngredientStore가 담당, 이 화면은 그리기와 사용자 동작 전달만

struct FridgeView: View {
    @Environment(IngredientStore.self) private var store

    @State private var showAddSheet = false         // 추가 시트 표시 여부
    @State private var editing: Ingredient?         // 수정할 재료 (값이 들어오면 수정 시트가 열림)

    var body: some View {
        content
            .navigationTitle("재료 관리")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Label("재료 추가", systemImage: "plus")      // 상단 바에서는 아이콘만 보임
                    }
                }
            }
            .task {                                     // 화면이 나타날 때마다 서버에서 다시 조회
                await store.load()
            }
            .sheet(isPresented: $showAddSheet) {        // 추가 시트 (showAddSheet가 true일 때 아래에서 양식 화면이 올라옴)
                IngredientFormView(editing: nil)
            }
            .sheet(item: $editing) { ingredient in      // 수정 시트 (editing에 값이 들어오면 그 재료를 넘겨서 열림)
                IngredientFormView(editing: ingredient)
            }
            .alert("오류", isPresented: errorBinding) {
                if !store.hasLoaded {                   // 처음 조회에 실패한 경우에만 다시 시도 버튼
                    Button("다시 시도") {
                        Task { await store.load() }
                    }
                }
                Button("확인", role: .cancel) { }
            } message: {
                Text(store.errorMessage ?? "")
            }
    }

    // MARK: - 상태별 화면

    @ViewBuilder // if/else로 서로 다른 종류의 화면을 돌려줄 수 있게 함 (body에는 자동 적용)
    private var content: some View {
        if !store.hasLoaded {
            // 아직 한 번도 불러오지 못함 → 로딩 표시
            ProgressView("불러오는 중...")
        } else if store.ingredients.isEmpty {
            // 불러왔는데 재료가 0개 → 빈 화면 안내 + 추가 버튼
            ContentUnavailableView {
                Label("아직 등록된 재료가 없어요", systemImage: "refrigerator")
            } description: {
                Text("냉장고에 있는 재료를 추가해 보세요")
            } actions: {
                Button("재료 추가") { showAddSheet = true }
                    .buttonStyle(.borderedProminent)
            }
        } else {
            // 재료 목록
            List {
                ForEach(store.ingredients) { ingredient in
                    Button {
                        editing = ingredient          // 누른 줄의 재료를 기억 → 수정 시트 열림
                    } label: {
                        IngredientRow(ingredient: ingredient)
                    }
                }
                .onDelete { offsets in                // 왼쪽으로 밀어서 삭제(IOS 표준)
                    let targets = offsets.map { store.ingredients[$0] }    // 위치 → 재료 (삭제 전에 미리 꺼내 둠)
                    Task {
                        for ingredient in targets {
                            await store.delete(ingredient)
                        }
                    }
                }
            }
            .refreshable {                            // 아래로 당겨서 새로고침
                await store.load()
            }
        }
    }

    // errorMessage(String?)를 알림창용 Bool Binding으로 변환
    private var errorBinding: Binding<Bool> {
        Binding(
            get: { store.errorMessage != nil },                 // 문구가 있으면 알림창 표시
            set: { if !$0 { store.errorMessage = nil } }        // 알림창이 닫히면(false) 문구 지움
        )
    }
}

// MARK: - 재료 한 줄

private struct IngredientRow: View {
    let ingredient: Ingredient

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(ingredient.name)
                    .foregroundStyle(.primary)
                if !ingredient.isMatched {                      // 재료 사전에 연결되지 않은 재료 (트리거가 master_id를 못 채움)
                    Text("사전 미등록")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            Spacer()
            Text(amountText)
                .foregroundStyle(.secondary)
        }
    }

    // "300g · 2개" 형식 (없는 값은 생략)
    private var amountText: String {
        var parts: [String] = []
        if let weight = ingredient.weight {
            parts.append("\(weight.formatted())g")
        }
        if let count = ingredient.count {
            parts.append("\(count)개")
        }
        return parts.joined(separator: " · ")
    }
}

#Preview {
    NavigationStack {
        FridgeView()
    }
    .environment(IngredientStore())
}
