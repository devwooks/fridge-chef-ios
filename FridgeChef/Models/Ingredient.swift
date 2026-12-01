import Foundation

// nonisolated = 화면을 띄우는 코드가 아니고 단순 데이터이기 때문에 어느 스레드에서 사용해도 무관하다는 의미
// 냉장고 재료 Model: ingredients_user 테이블의 데이터 모양을 Swift 타입으로 정의
// Ingredient: 조회 결과(JSON → Swift), IngredientInput: 추가·수정할 내용(Swift → JSON)

// MARK: - 조회용

// 재료 1개 = ingredients_user 테이블의 1행
nonisolated struct Ingredient: Decodable, Identifiable { //Decodable = JSON -> Swift 변환 가능, Identifiable = SwiftUI가 id 값을 통해 List에 나열될 열을 구분할 수 있음 (Identifiable을 사용하는 약속)
    let id: Int             // bigint, PK (수정·삭제할 때 어떤 행인지 지정)
    let masterID: Int?      // 재료 사전(ingredients_master) 연결. 사전에 없는 이름이면 nil
    let name: String        // 사용자가 입력한 이름 (트리거가 앞뒤 공백 제거)
    let weight: Double?     // 무게(g), 입력 안 하면 nil
    let count: Int?         // 개수, 입력 안 하면 nil

    // DB 컬럼 이름(snake_case) ↔ Swift 속성 이름(camelCase) 연결 -> camelCase로 이름을 규정하기 위함일 뿐
    enum CodingKeys: String, CodingKey {
        case id
        case masterID = "master_id"
        case name
        case weight
        case count
    }

    // 재료 사전에 연결되었는지 (레시피 추천 계산에 쓰일 수 있는 재료인지)
    var isMatched: Bool {
        masterID != nil
    }
}

// MARK: - 추가·수정용

// 앱이 서버에 보내는 내용: 사용자가 입력하는 3가지만
// id(DB가 생성), user_id(기본값 auth.uid()), master_id(트리거가 채움)는 보내지 않음
nonisolated struct IngredientInput: Encodable {
    var name: String
    var weight: Double?
    var count: Int?

    enum CodingKeys: String, CodingKey {
        case name
        case weight
        case count
    }

    // nil인 값도 JSON에 null로 넣어서 보냄
    // (기본 동작은 nil인 키를 아예 빼고 보냄 → 수정할 때 "무게 지우기"가 반영되지 않음)
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(weight, forKey: .weight)
        try container.encode(count, forKey: .count)
    }
}
