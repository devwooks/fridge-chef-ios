//
//  IngredientService.swift
//  FridgeChef
//
//  Created by 이성욱 on 12/2/26.
//

import Foundation
import Supabase

// 재료 Service: ingredients_user 테이블과 통신 (조회·추가·수정·삭제)
// user_id는 다루지 않음 → JWT(Authorization 헤더) + RLS + 기본값 auth.uid()가 처리

enum IngredientService {    // 객체 생성 없이 IngredientService.fetchAll()로 호출 가능하도록 구현

    private static let table = "ingredients_user"
    private static let columns = "id, master_id, name, weight, count"   // Ingredient Model과 같은 컬럼만 요청

    // MARK: - C: 추가

    // 재료 추가 후 DB에 실제로 저장된 행을 돌려받음 (id 생성, 트리거가 정리한 name, master_id 포함)
    // POST /rest/v1/ingredients_user  +  {"name": ..., "weight": ..., "count": ...}
    static func add(_ input: IngredientInput) async throws -> Ingredient {
        try await supabase      // 아래 메소드는 패키지에서 지원하는 함수로 HTTP 요청을 조립 및 전송하는 기능이 들어있음
            .from(table)        // HTTP 요청의 주소를 '/rest/v1/ingredients_user' 로 정함
            .insert(input)      // HTTP의 메소드 'POST'로 지정 + IngredientInput을 JSON으로 인코딩 => 'Content-Type: application/JSON'
            .select(columns)    // HTTP 주소에 ?select=id,masterid,... 추가 + 'Prefer: return = representation' (저장한 행을 리턴받음)
            .single()           // Header에 'Accept: application/vnd.pgrst.object+json' 결과는 객체 하나(배열X)로 달라는 규칙
            .execute()          // apikey 헤더와 Keychain의 토큰으로 Authorization: Bearer ... 헤더 추가 -> URLSession으로 전송
            .value              // 받은 응답 JSON을 Ingredient로 디코딩
    }

    // MARK: - R: 조회

    // 내 재료 전체 (이름순)
    // GET /rest/v1/ingredients_user?select=id,master_id,name,weight,count&order=name.asc
    static func fetchAll() async throws -> [Ingredient] {
        try await supabase
            .from(table)
            .select(columns)
            .order("name")      // order by "name" + asc로 동작(삼항연산자 기본값)
            .execute()          // 여기서 HTTP 요청 전송
            .value              // JSON 배열 → [Ingredient] (함수의 반환 타입으로 추론)
    }

    // MARK: - U: 수정

    // id로 지정한 재료를 수정 후 수정된 행을 돌려받음 (내 행이 아니면 0행 → .single()이 에러)
    // PATCH /rest/v1/ingredients_user?id=eq.{id}  +  {"name": ..., "weight": ..., "count": ...}
    static func update(id: Int, with input: IngredientInput) async throws -> Ingredient {
        try await supabase
            .from(table)
            .update(input)          // HTTP의 메서드 PATCH
            .eq("id", value: id)    // WHERE id = {id}  (+ RLS가 AND auth.uid() = user_id 추가)
                                    // 재료 수정 전 fetchAll() 함수를 통해 사용자의 모든 재료들의 정보를 불러오며, 이 정보들은 배열로 저장되어 있기 때문에 사용자가 수정하려는 재료를 선택할 때 id 값을 불러올 수 있음 -> Model에서 Identifiable을 사용한 이유
            .select(columns)
            .single()
            .execute()
            .value
    }

    // MARK: - D: 삭제

    // id로 지정한 재료 삭제 (내 행이 아니면 RLS 때문에 0행 삭제, 에러는 없음)
    // DELETE /rest/v1/ingredients_user?id=eq.{id}
    static func delete(id: Int) async throws {
        try await supabase
            .from(table)
            .delete()
            .eq("id", value: id)    // Update와 동일하게 작동ㅌ
            .execute()
    }
}
