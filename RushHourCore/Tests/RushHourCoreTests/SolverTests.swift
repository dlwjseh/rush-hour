import Testing
@testable import RushHourCore

/// 풀이를 실제로 두어 본다. 솔버가 "답"이라고 내놓은 게 정말 답인지 확인하는 유일한 방법이다.
/// 수가 하나라도 둘 수 없으면 여기서 던진다.
@discardableResult
private func replay(_ solution: [Move], on board: Board) throws -> Board {
    var game = Game(board: board)
    for move in solution {
        try game.play(move)
    }
    return game.board
}

@Suite("솔버 · 기본")
struct SolverBasicsTests {

    @Test("이미 풀린 보드는 0수")
    func alreadySolved() throws {
        let board = try Board(vehicles: [
            Vehicle(id: 0, row: 2, col: 4, length: 2, orientation: .horizontal, isTarget: true)
        ])
        let result = Solver.analyze(board)
        #expect(result.solution == [])
        #expect(result.minimumMoves == 0)
    }

    @Test("한 수면 되는 보드는 한 수로 푼다")
    func oneMove() throws {
        let board = try Board(vehicles: [
            Vehicle(id: 0, row: 2, col: 0, length: 2, orientation: .horizontal, isTarget: true)
        ])
        #expect(Solver.solve(board) == [Move(vehicleID: 0, steps: 4)])
    }

    @Test("샘플 보드의 최단은 2수다")
    func sampleTakesTwo() throws {
        // 손으로 푼 것과 같은 수가 나와야 한다.
        let solution = try #require(Solver.solve(Board.sample))
        #expect(solution.count == 2)
        #expect(try replay(solution, on: Board.sample).isSolved)
    }

    @Test("힌트는 최단 풀이의 첫 수다")
    func hint() throws {
        let hint = try #require(Solver.hint(for: Board.sample))
        #expect(hint == Solver.solve(Board.sample)?.first)
        #expect(Board.sample.canPlay(hint))
    }
}

@Suite("솔버 · 정답 검증")
struct SolverCorrectnessTests {

    @Test("풀이를 그대로 두면 실제로 풀린다", arguments: [Board.sample, Board.classic])
    func solutionActuallySolves(board: Board) throws {
        let solution = try #require(Solver.solve(board))
        // 한 수라도 못 두면 play가 던진다 — 규칙을 어긴 풀이는 여기서 걸린다.
        #expect(try replay(solution, on: board).isSolved)
    }

    @Test("최단이다 — 한 수를 빼면 안 풀린다", arguments: [Board.sample, Board.classic])
    func solutionIsShortest(board: Board) throws {
        let solution = try #require(Solver.solve(board))
        let oneShort = Array(solution.dropLast())
        #expect(try replay(oneShort, on: board).isSolved == false)
    }

    @Test("정식 카드 1번은 알려진 대로 8수다")
    func classicMatchesPublishedAnswer() throws {
        // 내가 만든 보드에서 내 솔버가 내놓은 답은 스스로를 증명하지 못한다.
        // 정답이 밖에 알려진 보드로 맞춰 본다.
        let result = Solver.analyze(Board.classic)
        #expect(result.minimumMoves == 8)
        #expect(result.difficulty == .beginner)
    }

    @Test("못 푸는 보드는 nil을 준다")
    func unsolvable() throws {
        // 세로 6칸 트럭 넷이 2~5열을 통째로 막고 있다. 아무도 못 움직인다.
        let board = try Board(vehicles: [
            Vehicle(id: 0, row: 2, col: 0, length: 2, orientation: .horizontal, isTarget: true)
        ] + (2...5).map {
            Vehicle(id: $0, row: 0, col: $0, length: 6, orientation: .vertical)
        })
        let result = Solver.analyze(board)
        #expect(result.solution == nil)
        #expect(result.isSolvable == false)
        #expect(result.didHitLimit == false)   // 한계에 걸린 게 아니라 정말 못 푼다
        #expect(result.difficulty == nil)
    }

    @Test("한계에 걸리면 못 푸는 것과 구분해서 알려준다")
    func limitIsDistinguishable() {
        // 상한을 1로 조여서 일부러 끊는다. 이때의 nil은 "못 푼다"가 아니다.
        let result = Solver.analyze(Board.classic, limit: 1)
        #expect(result.solution == nil)
        #expect(result.didHitLimit)
    }
}

@Suite("솔버 · 난이도")
struct DifficultyTests {

    @Test("수가 늘수록 등급이 올라간다")
    func gradesRise() {
        #expect(Solver.Difficulty(minimumMoves: 5) == .beginner)
        #expect(Solver.Difficulty(minimumMoves: 12) == .intermediate)
        #expect(Solver.Difficulty(minimumMoves: 22) == .advanced)
        #expect(Solver.Difficulty(minimumMoves: 40) == .expert)
        #expect(Solver.Difficulty(minimumMoves: 5) < Solver.Difficulty(minimumMoves: 40))
    }

    @Test("두 보드의 난이도를 재서 찍어 본다")
    func reportsBoards() {
        for (name, board) in [("sample", Board.sample), ("classic", Board.classic)] {
            let result = Solver.analyze(board)
            let moves = result.minimumMoves.map(String.init) ?? "못 품"
            let grade = result.difficulty?.label ?? "-"
            print("[\(name)] 최단 \(moves)수 · \(grade) · 살펴본 배치 \(result.exploredStates)개")
        }
    }
}

@Suite("솔버 · 상태 열쇠")
struct StateKeyTests {

    @Test("같은 배치는 같은 열쇠")
    func sameBoardSameKey() throws {
        let moved = try Board.sample.moved(Move(vehicleID: 4, steps: 1))
        let back = try moved.moved(Move(vehicleID: 4, steps: -1))
        #expect(back.stateKey == Board.sample.stateKey)
    }

    @Test("차 한 대만 달라도 열쇠가 달라진다")
    func differentBoardDifferentKey() throws {
        let moved = try Board.sample.moved(Move(vehicleID: 4, steps: 1))
        #expect(moved.stateKey != Board.sample.stateKey)
    }

    @Test("도달 가능한 배치들의 열쇠가 서로 안 겹친다")
    func keysDoNotCollide() {
        // 열쇠가 겹치면 탐색이 가 보지도 않은 배치를 "가 봤다"고 넘겨서
        // 최단이 아닌 답을 내거나 답을 놓친다. 조용히 틀리는 종류의 버그다.
        var seen: [UInt64: Board] = [:]
        var queue = [Board.classic]
        seen[Board.classic.stateKey] = Board.classic

        while let board = queue.popLast() {
            for move in board.legalMoves {
                let next = board.movedUnchecked(move)
                if let existing = seen[next.stateKey] {
                    #expect(existing.vehicles == next.vehicles, "열쇠 \(next.stateKey)가 겹쳤다")
                } else {
                    seen[next.stateKey] = next
                    queue.append(next)
                }
            }
        }
        print("classic 도달 가능 배치 \(seen.count)개 — 열쇠 충돌 없음")
    }
}
