//
//  IngredientStore.swift
//  FridgeChef
//
//  Created by 이성욱 on 12/8/26.
//

import Foundation

// 재료 Store: 내 냉장고 재료 목록을 앱 메모리에 보관하고, 여러 화면(재료 관리, 레시피 추천)이 공유
// 규칙: 서버(IngredientService) 요청이 성공한 뒤에만 배열을 바꿈 → 화면과 DB가 어긋나지 않게
// DB가 원본, 이 배열은 화면 표시용 사본 (앱 종료 시 사라짐, 로그아웃 시 clear()로 비움)

@Observable
final class IngredientStore {

    // MARK: - 상태 (화면은 읽기만)

    private(set) var ingredients: [Ingredient] = []     // 내 재료 목록 (이름순)
    private(set) var isLoading = false                  // 조회 중인지 (로딩 표시용)
    private(set) var hasLoaded = false                  // 조회에 한 번이라도 성공했는지 ("재료 0개"와 "아직 안 불러옴" 구분)
    var errorMessage: String?                           // 오류 문구. 화면의 알림창이 닫힐 때 nil로 되돌려야 하므로 var

    // MARK: - R: 조회

    // 서버에서 내 재료 전체를 다시 받아 배열을 통째로 교체
    func load() async {
        isLoading = true
        defer { isLoading = false } // defer 문법은 함수가 끝날 때 반드시 수행하는 함수 (Java의 finally)
        do {
            ingredients = try await IngredientService.fetchAll() // fetchAll() <- DB에서 재료 조회하는 함수
            hasLoaded = true
        } catch { // 예외처리
            errorMessage = "재료를 불러오지 못했어요.\n\(error.localizedDescription)"
        }
    }

    // MARK: - C: 추가

    // 성공하면 true (입력 시트를 닫을 수 있음), 실패하면 false (시트 유지)
    @discardableResult
    func add(_ input: IngredientInput) async -> Bool {
        do {
            let added = try await IngredientService.add(input)     // 서버에 저장 → DB가 만든 행
            ingredients.append(added)                              // 성공했을 때만 배열에 추가
            sortByName()
            return true
        } catch { // 예외처리
            errorMessage = "재료를 추가하지 못했어요.\n\(error.localizedDescription)"
            return false
        }
    }

    // MARK: - U: 수정

    @discardableResult
    func update(_ ingredient: Ingredient, with input: IngredientInput) async -> Bool {
        do {
            let updated = try await IngredientService.update(id: ingredient.id, with: input)
            if let index = ingredients.firstIndex(where: { $0.id == updated.id }) {   // 배열에서 update.id와 id가 같은 항목을 찾음 = 반복문과 유사
                ingredients[index] = updated                                          // 수정된 행으로 교체
            }
            sortByName()                                                              // 이름이 바뀌었을 수 있으므로
            return true
        } catch { // 예외처리
            errorMessage = "재료를 수정하지 못했어요.\n\(error.localizedDescription)"
            return false
        }
    }

    // MARK: - D: 삭제

    func delete(_ ingredient: Ingredient) async {
        do {
            try await IngredientService.delete(id: ingredient.id)
            ingredients.removeAll(where: { $0.id == ingredient.id })   // 성공했을 때만 배열에서 제거
        } catch { // 예외처리
            errorMessage = "재료를 삭제하지 못했어요.\n\(error.localizedDescription)"
        }
    }

    // MARK: - 메모리 비우기

    // 로그아웃 등으로 사용자가 바뀔 때 이전 사용자의 재료를 메모리에서 지움 (FridgeChefApp에서 호출)
    func clear() {
        ingredients = []
        hasLoaded = false
        errorMessage = nil
    }

    // MARK: - 내부 도우미

    // fetchAll()과 같은 이름순 유지
    private func sortByName() {
        ingredients.sort { $0.name < $1.name } // Timesort 정렬방식 사용 -> 작은 크기의 배열은 삽입정렬
    }
}
