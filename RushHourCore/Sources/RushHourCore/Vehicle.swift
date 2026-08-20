/// 차가 놓인 방향. 러시아워에서 차는 놓인 방향으로만 움직인다 — 회전은 없다.
public enum Orientation: Sendable, Hashable {
    case horizontal
    case vertical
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

    public init(
        id: Int,
        row: Int,
        col: Int,
        length: Int,
        orientation: Orientation,
        isTarget: Bool = false
    ) {
        self.id = id
        self.row = row
        self.col = col
        self.length = length
        self.orientation = orientation
        self.isTarget = isTarget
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
        let kind = isTarget ? "TARGET" : (length == 3 ? "truck" : "car")
        let dir = orientation == .horizontal ? "H" : "V"
        return "#\(id) \(kind) \(dir)\(length) @(\(row), \(col))"
    }
}
