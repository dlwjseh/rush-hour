import RushHourCore

/// 레벨별로 손으로 지정한 차 색.
///
/// **목표차 색은 기본값이 `Diorama.tomato`일 뿐, 고정은 아니다** — `targetColors`에 적으면
/// 그 레벨의 목표차는 그 색으로 그려진다. 목표차를 tomato가 아닌 색으로 두면 tomato를
/// 방해차 색으로도 쓸 수 있다(둘 다 빨강이면 헷갈리므로 그럴 땐 피해라).
/// `make-level` 스킬이 새 판을 넣을 때 이 표에 같이 한 줄을 더한다.
///
/// 색은 차 id(1, 2, 3 ...) 순서대로 적는다. id는 `Level.parse`가 격자에서 글자가
/// **처음 등장한 순서**로 매기므로, 판을 쓸 때 자동차 목록을 격자에 처음 나오는 순서
/// 그대로 적으면 이 배열도 같은 순서가 된다.
///
/// 표에 없는 레벨이거나 배열 길이가 차 수보다 모자라면 `Diorama.bodyColor(forVehicleID:)`의
/// 자동 순환으로 조용히 넘어간다 — 색을 안 정해도 판은 뜬다.
enum LevelPalette {
    static let colors: [String: [DioramaColor]] = [
        // A(초록) B(노란버스) D(보라) E(파랑) — C는 목표차라 여기 없다(기본값 tomato).
        "1": [Diorama.leaf, Diorama.mustard, Diorama.lilac, Diorama.blue],
        // B(노란버스) C(초록) D(빨간소방차) — A는 목표차(하양, 아래 targetColors).
        "2": [Diorama.mustard, Diorama.leaf, Diorama.tomato],
    ]

    /// 목표차 색을 기본값(tomato) 대신 다른 색으로 두는 레벨만 여기 적는다.
    static let targetColors: [String: DioramaColor] = [
        "2": Diorama.ivory,
    ]

    /// 3칸차 중 트럭이 아니라 **버스**로 그릴 차의 id들.
    ///
    /// 2칸차는 항상 승용차라 여기 올 일이 없다. 표에 없는 3칸차는 지금까지처럼 트럭으로
    /// 그려진다 — `make-level` 스킬이 자동차 목록에서 "버스"라고 부른 차를 여기 추가한다.
    static let busVehicles: [String: Set<Int>] = [
        "1": [2],
        "2": [1],
    ]

    static func color(of vehicle: Vehicle, in levelName: String) -> DioramaColor {
        if vehicle.isTarget { return targetColors[levelName] ?? Diorama.tomato }
        guard let list = colors[levelName], vehicle.id >= 1, vehicle.id <= list.count else {
            return Diorama.bodyColor(forVehicleID: vehicle.id)
        }
        return list[vehicle.id - 1]
    }

    static func kind(of vehicle: Vehicle, in levelName: String) -> VehicleKind {
        guard vehicle.length >= 3 else { return .car }
        return busVehicles[levelName]?.contains(vehicle.id) == true ? .bus : .truck
    }
}
