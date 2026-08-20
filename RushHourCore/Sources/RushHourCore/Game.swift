/// 진행 중인 한 판. 보드 + 지금까지 둔 수 + 되돌리기.
///
/// `Board`는 "지금 배치"만 알고 과거를 모른다. 그 위에 시간을 얹은 게 이 타입이다.
///
/// 값 타입인 건 의도다 — 6단계에서 앱이 이걸 `@Observable` 모델 안에 넣어 들고 있게 되는데,
/// 그때 SwiftUI 의존성은 앱 쪽에 남고 규칙은 여기 그대로 있다.
public struct Game: Sendable {

    /// 처음 배치. 리셋의 기준점이라 끝까지 안 바뀐다.
    public let initialBoard: Board

    public private(set) var board: Board

    /// 지금까지 둔 수, 둔 순서대로.
    public private(set) var history: [Move]

    /// 되돌린 수들. 새 수를 두면 버려진다 — 텍스트 편집기의 실행 취소와 같은 규칙이다.
    public private(set) var undone: [Move]

    public init(board: Board) {
        self.initialBoard = board
        self.board = board
        self.history = []
        self.undone = []
    }

    // MARK: - 상태

    /// 플레이어에게 보여줄 이동 수. 몇 칸을 밀었든 한 번 민 게 1이다.
    public var moveCount: Int { history.count }

    public var isSolved: Bool { board.isSolved }

    public var canUndo: Bool { !history.isEmpty }
    public var canRedo: Bool { !undone.isEmpty }

    // MARK: - 두기

    /// 한 수 둔다. 둘 수 없는 수면 던지고 판은 그대로 남는다.
    public mutating func play(_ move: Move) throws {
        try board.apply(move)
        history.append(move)
        undone.removeAll()
    }

    /// 마지막 수를 물린다. 물린 수를 돌려준다 — 4단계에서 애니메이션을 태워야 한다.
    @discardableResult
    public mutating func undo() -> Move? {
        guard let last = history.popLast() else { return nil }
        // 방금 이 차가 비우고 나온 칸으로 되돌아가는 것이라 막힐 수가 없다.
        try! board.apply(last.reversed)
        undone.append(last)
        return last
    }

    /// 물렸던 수를 다시 둔다.
    @discardableResult
    public mutating func redo() -> Move? {
        guard let next = undone.popLast() else { return nil }
        // 되돌리기가 만들어 낸 배치라 이 수는 반드시 가능하다.
        try! board.apply(next)
        history.append(next)
        return next
    }

    /// 처음 배치로 되돌린다. 기록도 같이 지운다.
    public mutating func reset() {
        board = initialBoard
        history.removeAll()
        undone.removeAll()
    }
}
