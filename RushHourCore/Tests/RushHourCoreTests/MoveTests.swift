import Testing
@testable import RushHourCore

/// 테스트마다 필요한 배치만 적으려고 쓰는 헬퍼.
/// 빨간 차는 출구 행(2행) 맨 왼쪽에 두 칸짜리로 기본 배치한다.
private func makeBoard(
    _ extra: [Vehicle] = [],
    target: Vehicle = Vehicle(id: 0, row: 2, col: 0, length: 2, orientation: .horizontal, isTarget: true)
) throws -> Board {
    try Board(vehicles: [target] + extra)
}

@Suite("이동 범위")
struct MovementRangeTests {

    @Test("텅 빈 행에서는 벽까지 간다")
    func openRow() throws {
        // (2,0)-(2,1) 빨간 차 하나뿐. 뒤로는 벽, 앞으로는 (2,2)~(2,5) 네 칸.
        let board = try makeBoard()
        #expect(board.movementRange(of: 0) == 0...4)
    }

    @Test("앞뒤가 막히면 범위가 0으로 줄어든다")
    func fullyBlocked() throws {
        let board = try makeBoard(
            [Vehicle(id: 1, row: 2, col: 4, length: 2, orientation: .horizontal)],
            target: Vehicle(id: 0, row: 2, col: 2, length: 2, orientation: .horizontal, isTarget: true)
        )
        // 앞은 #1이 (2,4)를 막고, 뒤로는 (2,1),(2,0)이 비어 있다
        #expect(board.movementRange(of: 0) == -2...0)
    }

    @Test("세로 차는 위아래로 잰다")
    func verticalRange() throws {
        let board = try makeBoard([
            Vehicle(id: 1, row: 2, col: 3, length: 2, orientation: .vertical)
        ])
        // (2,3)-(3,3). 위로 2칸, 아래로 2칸.
        #expect(board.movementRange(of: 1) == -2...2)
    }

    @Test("없는 차를 물어보면 제자리")
    func unknownVehicle() throws {
        let board = try makeBoard()
        #expect(board.movementRange(of: 99) == 0...0)
    }
}

@Suite("한 수 두기")
struct ApplyMoveTests {

    @Test("민 만큼 차가 옮겨간다")
    func moves() throws {
        let board = try makeBoard()
        let next = try board.moved(Move(vehicleID: 0, steps: 3))
        #expect(next.vehicle(id: 0)?.col == 3)
        #expect(next.vehicle(id: 0)?.maxCol == 4)
    }

    @Test("옮기고 나면 grid도 같이 맞는다")
    func gridStaysInSync() throws {
        // grid는 vehicles를 베낀 것이라, 어긋나도 오류가 안 나고 조용히 틀린다.
        // 이 판을 통째로 훑어서 두 표현이 일치하는지 본다.
        var board = Board.sample
        try board.apply(Move(vehicleID: 4, steps: 1))
        try board.apply(Move(vehicleID: 0, steps: 3))

        let occupied = Set(board.vehicles.flatMap(\.cells))
        for row in 0..<Board.size {
            for col in 0..<Board.size {
                let cell = Cell(row: row, col: col)
                #expect(board.isEmpty(cell) == !occupied.contains(cell), "\(cell)이 어긋났다")
            }
        }
        for vehicle in board.vehicles {
            for cell in vehicle.cells {
                #expect(board.vehicleID(at: cell) == vehicle.id)
            }
        }
    }

    @Test("원본 보드는 안 바뀐다")
    func originalUntouched() throws {
        let board = try makeBoard()
        _ = try board.moved(Move(vehicleID: 0, steps: 2))
        #expect(board.vehicle(id: 0)?.col == 0)
    }

    @Test("음수는 뒤로 민다")
    func movesBackward() throws {
        let board = try makeBoard(
            target: Vehicle(id: 0, row: 2, col: 3, length: 2, orientation: .horizontal, isTarget: true)
        )
        let next = try board.moved(Move(vehicleID: 0, steps: -3))
        #expect(next.vehicle(id: 0)?.col == 0)
    }
}

@Suite("둘 수 없는 수")
struct IllegalMoveTests {

    @Test("벽 너머로는 못 간다")
    func offBoard() throws {
        let board = try makeBoard()
        #expect(throws: MoveError.offBoard(vehicleID: 0, at: Cell(row: 2, col: 6))) {
            try board.moved(Move(vehicleID: 0, steps: 5))
        }
    }

    @Test("다른 차에 막히면 못 간다")
    func blocked() throws {
        let board = try makeBoard([
            Vehicle(id: 1, row: 2, col: 3, length: 2, orientation: .horizontal)
        ])
        #expect(throws: MoveError.blocked(vehicleID: 0, by: 1, at: Cell(row: 2, col: 3))) {
            try board.moved(Move(vehicleID: 0, steps: 2))
        }
    }

    @Test("막힌 차를 뛰어넘을 수 없다")
    func cannotJumpOver() throws {
        // (2,2)에 벽처럼 서 있는 세로 차. 그 뒤 (2,3)은 비어 있다.
        // 도착 칸만 검사하는 구현이면 이게 통과해 버린다.
        let board = try makeBoard([
            Vehicle(id: 1, row: 1, col: 2, length: 2, orientation: .vertical)
        ])
        #expect(throws: MoveError.blocked(vehicleID: 0, by: 1, at: Cell(row: 2, col: 2))) {
            try board.moved(Move(vehicleID: 0, steps: 3))
        }
        #expect(board.canPlay(Move(vehicleID: 0, steps: 3)) == false)
    }

    @Test("0칸은 수가 아니다")
    func zeroSteps() throws {
        let board = try makeBoard()
        #expect(throws: MoveError.zeroSteps) {
            try board.moved(Move(vehicleID: 0, steps: 0))
        }
        #expect(board.canPlay(Move(vehicleID: 0, steps: 0)) == false)
    }

    @Test("없는 차는 못 민다")
    func unknownVehicle() throws {
        let board = try makeBoard()
        #expect(throws: MoveError.noSuchVehicle(id: 42)) {
            try board.moved(Move(vehicleID: 42, steps: 1))
        }
    }

    @Test("실패한 수는 보드를 건드리지 않는다")
    func failureLeavesBoardIntact() throws {
        var board = Board.sample
        let before = board
        #expect(throws: MoveError.self) {
            try board.apply(Move(vehicleID: 0, steps: 5))
        }
        #expect(board == before)
    }
}

@Suite("둘 수 있는 수 목록")
struct LegalMovesTests {

    @Test("목록의 수는 전부 실제로 둘 수 있다")
    func allLegalMovesApply() throws {
        let board = Board.sample
        let moves = board.legalMoves
        #expect(moves.isEmpty == false)
        for move in moves {
            #expect(throws: Never.self) { try board.moved(move) }
        }
    }

    @Test("한 칸씩이 아니라 거리마다 하나씩 나온다")
    func countsDistancesNotSteps() throws {
        // 빨간 차 하나뿐이면 앞으로 1·2·3·4칸 — 네 수.
        let board = try makeBoard()
        #expect(board.legalMoves.count == 4)
        #expect(board.legalMoves.allSatisfy { $0.vehicleID == 0 })
    }

    @Test("꽉 막힌 보드에서는 목록이 빈다")
    func noMoves() throws {
        // 6칸 트럭 여섯 대로 보드를 가득 채우면 아무도 못 움직인다.
        let board = try Board(vehicles: [
            Vehicle(id: 0, row: 2, col: 0, length: 6, orientation: .horizontal, isTarget: true)
        ] + (0..<6).filter { $0 != 2 }.map {
            Vehicle(id: $0 + 1, row: $0, col: 0, length: 6, orientation: .horizontal)
        })
        #expect(board.legalMoves.isEmpty)
    }
}
