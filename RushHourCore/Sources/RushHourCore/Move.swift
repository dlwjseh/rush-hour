/// 한 수 — 차 한 대를 놓인 방향으로 몇 칸 미는 것.
///
/// `steps`의 부호는 `Cell.advanced(by:along:)`와 같은 약속을 쓴다.
/// 가로 차는 **+가 오른쪽**, 세로 차는 **+가 아래**다.
///
/// 러시아워에서 한 수는 "몇 칸이든 한 번 미는 것"이다.
/// 3칸 미는 건 1수지 3수가 아니다 — 솔버의 최단 수 계산이 이 정의를 따른다.
public struct Move: Sendable, Hashable {
    public let vehicleID: Int
    public let steps: Int

    public init(vehicleID: Int, steps: Int) {
        self.vehicleID = vehicleID
        self.steps = steps
    }

    /// 이 수를 물린 수. 되돌리기가 이걸 그대로 둔다.
    public var reversed: Move {
        Move(vehicleID: vehicleID, steps: -steps)
    }
}

extension Move: CustomStringConvertible {
    /// 방향 화살표는 차의 방향을 알아야 정해지는데 `Move`는 그걸 모른다.
    /// 그래서 부호만 그대로 보여준다.
    public var description: String {
        "#\(vehicleID) \(steps > 0 ? "+" : "")\(steps)"
    }
}

/// 둘 수 없는 수인 이유들. 어디서 막혔는지까지 알려준다 —
/// 4단계 드래그 입력에서 "여기까지만 갈 수 있다"를 보여줘야 한다.
public enum MoveError: Error, Equatable, Sendable {
    case noSuchVehicle(id: Int)
    /// 0칸 이동은 수가 아니다. 되돌리기 기록이 더러워지는 걸 막는다.
    case zeroSteps
    case blocked(vehicleID: Int, by: Int, at: Cell)
    case offBoard(vehicleID: Int, at: Cell)
}
