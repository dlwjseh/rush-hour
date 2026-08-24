/// 차가 놓인 방향. 러시아워에서 차는 놓인 방향으로만 움직인다 — 회전은 없다.
public enum Orientation: Sendable, Hashable {
    case horizontal
    case vertical
}

/// 차가 어떤 차인지. 소방차·경찰차·구급차는 판을 쓴 사람이 지정한다.
///
/// **규칙에는 아무 영향이 없다.** 이동도, 승리 조건도, `Board.stateKey`도, 솔버도 종류를 안 본다 —
/// 소방차라고 더 못 움직이거나 하지 않는다. 여기 있는 건 순전히 **판의 내용**이다.
///
/// 아트가 아니라 판의 내용이라서 Core에 둔다. 미니어처 극장을 걷어내고 다른 그림으로 갈아도
/// "이 판의 저 차는 소방차"는 그대로 남는다 — 색이나 조형과 달리 이건 판을 쓴 사람의 결정이다.
///
/// 색과 조형을 앱이 자동으로 정하게 두지 않은 이유: 긴급차는 눈에 확 띄어서 **배치에 이유가 있어야**
/// 한다. `id`로 자동 배정하면 판을 한 칸 고칠 때마다 소방차가 다른 차로 옮겨 간다.
public enum VehicleKind: Sendable, Hashable {
    case regular
    case fire
    case police
    case ambulance

    /// 레벨 텍스트에 적는 이름. 읽는 쪽과 쓰는 쪽이 같은 표를 보게 한 곳에 둔다.
    public var label: String {
        switch self {
        case .regular:   "일반"
        case .fire:      "소방차"
        case .police:    "경찰차"
        case .ambulance: "구급차"
        }
    }

    public init?(label: String) {
        switch label {
        case "소방차":   self = .fire
        case "경찰차":   self = .police
        case "구급차":   self = .ambulance
        default:        return nil
        }
    }

    /// 이 종류가 요구하는 칸 수. 소방차·구급차는 3칸, 경찰차는 2칸이다.
    ///
    /// 조형이 길이를 깔고 있어서다 — 2칸짜리 소방차는 사다리를 얹을 화물칸이 없고,
    /// 3칸짜리 경찰차는 승용차 실루엣이 아니다. 일반 차만 둘 다 된다.
    public var requiredLength: Int? {
        switch self {
        case .regular:              nil
        case .fire, .ambulance:     3
        case .police:               2
        }
    }
}

/// 보드 위의 차 한 대.
///
/// `row`/`col`은 차가 차지하는 칸 중 가장 왼쪽 위 칸을 가리킨다.
/// 길이 2는 승용차, 3은 트럭이지만 규칙상 구분은 없고 길이만 다르다.
public struct Vehicle: Sendable, Hashable, Identifiable {
    public let id: Int
    public var row: Int
    public var col: Int
    public let length: Int
    public let orientation: Orientation
    /// 출구로 빼내야 하는 빨간 차인지. 보드에 정확히 한 대만 있어야 한다.
    public let isTarget: Bool

    /// 겉모습만 가르는 종류. 규칙은 이 값을 안 본다 — `VehicleKind` 참고.
    public let kind: VehicleKind

    public init(
        id: Int,
        row: Int,
        col: Int,
        length: Int,
        orientation: Orientation,
        isTarget: Bool = false,
        kind: VehicleKind = .regular
    ) {
        self.id = id
        self.row = row
        self.col = col
        self.length = length
        self.orientation = orientation
        self.isTarget = isTarget
        self.kind = kind
    }

    /// 차가 실제로 덮고 있는 칸들. 머리부터 꼬리 순서.
    public var cells: [Cell] {
        (0..<length).map { offset in
            switch orientation {
            case .horizontal: Cell(row: row, col: col + offset)
            case .vertical:   Cell(row: row + offset, col: col)
            }
        }
    }

    /// 오른쪽 끝 칸의 열. 가로 차가 출구에 닿았는지 볼 때 쓴다.
    public var maxCol: Int {
        orientation == .horizontal ? col + length - 1 : col
    }

    /// 아래쪽 끝 칸의 행.
    public var maxRow: Int {
        orientation == .vertical ? row + length - 1 : row
    }

    /// 진행 방향 앞쪽 끝 칸 — 가로면 오른쪽, 세로면 아래.
    public var head: Cell { Cell(row: maxRow, col: maxCol) }

    /// 진행 방향 뒤쪽 끝 칸 — `row`/`col`이 가리키는 그 칸.
    public var tail: Cell { Cell(row: row, col: col) }

    /// 놓인 방향으로 `steps`칸 옮긴 차.
    ///
    /// 갈 수 있는지는 따지지 않는다. 판단은 보드가 한다.
    public func moved(by steps: Int) -> Vehicle {
        var copy = self
        switch orientation {
        case .horizontal: copy.col += steps
        case .vertical:   copy.row += steps
        }
        return copy
    }
}

extension Vehicle: CustomStringConvertible {
    public var description: String {
        let shape = isTarget ? "TARGET" : (length == 3 ? "truck" : "car")
        let dir = orientation == .horizontal ? "H" : "V"
        let mark = kind == .regular ? "" : " \(kind.label)"
        return "#\(id) \(shape)\(mark) \(dir)\(length) @(\(row), \(col))"
    }
}
