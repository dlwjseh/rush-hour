import Testing
@testable import RushHourCore

@Suite("한 판 진행")
struct GameTests {

    @Test("둔 수만큼 이동 수가 는다")
    func countsMoves() throws {
        var game = Game(board: Board.sample)
        #expect(game.moveCount == 0)

        try game.play(Move(vehicleID: 4, steps: 1))
        #expect(game.moveCount == 1)

        // 세 칸을 밀어도 1수다
        try game.play(Move(vehicleID: 0, steps: 3))
        #expect(game.moveCount == 2)
    }

    @Test("둘 수 없는 수는 기록에 남지 않는다")
    func illegalMoveIsNotRecorded() throws {
        var game = Game(board: Board.sample)
        #expect(throws: MoveError.self) {
            try game.play(Move(vehicleID: 0, steps: 3))   // #4가 출구를 막고 있다
        }
        #expect(game.moveCount == 0)
        #expect(game.board == Board.sample)
    }

    /// 손으로 푼 풀이를 그대로 두면서 매 수를 찍는다.
    /// 규칙이 맞는지는 `#expect`가 보지만, 사람이 눈으로 확인하는 건 이 출력이다.
    @Test("샘플 보드를 실제로 푼다")
    func solvesSample() throws {
        var game = Game(board: Board.sample)
        #expect(game.isSolved == false)

        print("\n[시작]\n\(game.board)")

        let solution = [
            (Move(vehicleID: 4, steps: 1), "#4 세로 트럭을 한 칸 내려 출구를 연다"),
            (Move(vehicleID: 0, steps: 3), "빨간 차를 오른쪽 벽까지 민다")
        ]
        for (move, why) in solution {
            try game.play(move)
            print("\n[\(game.moveCount)수] \(move) — \(why)\n\(game.board)")
        }

        #expect(game.isSolved)
        print("\n→ \(game.moveCount)수 만에 탈출\n")
    }
}

@Suite("되돌리기")
struct UndoTests {

    @Test("되돌리면 직전 배치로 돌아온다")
    func undoRestores() throws {
        var game = Game(board: Board.sample)
        try game.play(Move(vehicleID: 4, steps: 1))

        #expect(game.canUndo)
        #expect(game.undo() == Move(vehicleID: 4, steps: 1))
        #expect(game.board == Board.sample)
        #expect(game.moveCount == 0)
        #expect(game.canUndo == false)
    }

    @Test("여러 수를 끝까지 되돌리면 처음으로 돌아온다")
    func undoAll() throws {
        var game = Game(board: Board.sample)
        try game.play(Move(vehicleID: 4, steps: 1))
        try game.play(Move(vehicleID: 0, steps: 3))
        #expect(game.isSolved)

        while game.canUndo { game.undo() }
        #expect(game.board == Board.sample)
        #expect(game.isSolved == false)
    }

    @Test("되돌릴 게 없으면 nil")
    func undoOnEmpty() {
        var game = Game(board: Board.sample)
        #expect(game.undo() == nil)
        #expect(game.moveCount == 0)
    }

    @Test("다시 실행하면 되돌린 수가 되살아난다")
    func redo() throws {
        var game = Game(board: Board.sample)
        try game.play(Move(vehicleID: 4, steps: 1))
        let after = game.board

        game.undo()
        #expect(game.canRedo)
        #expect(game.redo() == Move(vehicleID: 4, steps: 1))
        #expect(game.board == after)
        #expect(game.moveCount == 1)
        #expect(game.canRedo == false)
    }

    @Test("되돌린 뒤 새 수를 두면 다시 실행은 버려진다")
    func newMoveDropsRedo() throws {
        var game = Game(board: Board.sample)
        try game.play(Move(vehicleID: 4, steps: 1))
        game.undo()
        #expect(game.canRedo)

        try game.play(Move(vehicleID: 7, steps: 1))
        #expect(game.canRedo == false)
        #expect(game.moveCount == 1)
    }

    @Test("리셋은 기록까지 지운다")
    func reset() throws {
        var game = Game(board: Board.sample)
        try game.play(Move(vehicleID: 4, steps: 1))
        try game.play(Move(vehicleID: 0, steps: 3))

        game.reset()
        #expect(game.board == Board.sample)
        #expect(game.moveCount == 0)
        #expect(game.canUndo == false)
        #expect(game.canRedo == false)
    }
}
