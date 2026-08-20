/// 보드 위의 한 칸. 왼쪽 위가 (0, 0), row는 아래로, col은 오른쪽으로 증가한다.
public struct Cell: Sendable, Hashable {
    public var row: Int
    public var col: Int

    public init(row: Int, col: Int) {
        self.row = row
        self.col = col
    }
}

extension Cell {
    /// 주어진 방향을 따라 `steps`칸 떨어진 칸.
    ///
    /// 가로는 +가 오른쪽, 세로는 +가 아래다. 이 부호 약속을 `Move.steps`가 그대로 쓴다.
    /// 보드 밖 좌표도 그냥 만들어 준다 — 범위 판단은 `Board`가 한다.
    public func advanced(by steps: Int, along orientation: Orientation) -> Cell {
        switch orientation {
        case .horizontal: Cell(row: row, col: col + steps)
        case .vertical:   Cell(row: row + steps, col: col)
        }
    }
}

extension Cell: CustomStringConvertible {
    public var description: String { "(\(row), \(col))" }
}
