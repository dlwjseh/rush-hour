import Testing
@testable import RushHourCore

@Suite("차 한 대")
struct VehicleTests {

    @Test("가로 차는 오른쪽으로 칸을 채운다")
    func horizontalCells() {
        let car = Vehicle(id: 1, row: 2, col: 1, length: 2, orientation: .horizontal)
        #expect(car.cells == [Cell(row: 2, col: 1), Cell(row: 2, col: 2)])
        #expect(car.maxCol == 2)
        #expect(car.maxRow == 2)
    }

    @Test("세로 트럭은 아래로 칸을 채운다")
    func verticalCells() {
        let truck = Vehicle(id: 2, row: 0, col: 0, length: 3, orientation: .vertical)
        #expect(truck.cells == [Cell(row: 0, col: 0), Cell(row: 1, col: 0), Cell(row: 2, col: 0)])
        #expect(truck.maxRow == 2)
        #expect(truck.maxCol == 0)
    }
}

@Suite("보드 유효성")
struct BoardValidationTests {

    /// 각 테스트가 필요한 부분만 바꿔 쓰도록, 최소한으로 올바른 보드를 만든다.
    private func makeBoard(
        _ extra: [Vehicle] = [],
        target: Vehicle = Vehicle(id: 0, row: 2, col: 0, length: 2, orientation: .horizontal, isTarget: true)
    ) throws -> Board {
        try Board(vehicles: [target] + extra)
    }

    @Test("올바른 배치는 통과한다")
    func validBoard() throws {
        let board = try makeBoard([
            Vehicle(id: 1, row: 0, col: 0, length: 2, orientation: .vertical)
        ])
        #expect(board.vehicles.count == 2)
        #expect(board.target.id == 0)
    }

    @Test("보드 밖으로 삐져나가면 거부한다")
    func rejectsOutOfBounds() {
        #expect(throws: BoardError.outOfBounds(vehicleID: 1)) {
            try makeBoard([
                Vehicle(id: 1, row: 5, col: 5, length: 3, orientation: .vertical)
            ])
        }
    }

    @Test("차가 겹치면 거부한다")
    func rejectsOverlap() {
        #expect(throws: BoardError.self) {
            try makeBoard([
                // 빨간 차가 (2,0)-(2,1)에 있는데 그 위로 지나간다
                Vehicle(id: 1, row: 0, col: 1, length: 3, orientation: .vertical)
            ])
        }
    }

    @Test("id가 겹치면 거부한다")
    func rejectsDuplicateID() {
        #expect(throws: BoardError.duplicateID(0)) {
            try makeBoard([
                Vehicle(id: 0, row: 0, col: 0, length: 2, orientation: .vertical)
            ])
        }
    }

    @Test("빨간 차가 없으면 거부한다")
    func rejectsMissingTarget() {
        #expect(throws: BoardError.noTarget) {
            try Board(vehicles: [
                Vehicle(id: 1, row: 0, col: 0, length: 2, orientation: .horizontal)
            ])
        }
    }

    @Test("빨간 차가 출구 행에 없으면 거부한다")
    func rejectsTargetOffExitRow() {
        #expect(throws: BoardError.targetMustBeOnExitRow(exitRow: 2)) {
            try Board(vehicles: [
                Vehicle(id: 0, row: 4, col: 0, length: 2, orientation: .horizontal, isTarget: true)
            ])
        }
    }

    @Test("빨간 차가 세로면 거부한다 — 출구로 나갈 수가 없다")
    func rejectsVerticalTarget() {
        #expect(throws: BoardError.targetMustBeHorizontal) {
            try Board(vehicles: [
                Vehicle(id: 0, row: 2, col: 0, length: 2, orientation: .vertical, isTarget: true)
            ])
        }
    }

    @Test("길이 1짜리는 차가 아니다")
    func rejectsLengthOne() {
        #expect(throws: BoardError.invalidLength(vehicleID: 1, length: 1)) {
            try makeBoard([
                Vehicle(id: 1, row: 0, col: 0, length: 1, orientation: .horizontal)
            ])
        }
    }
}

@Suite("보드 조회")
struct BoardLookupTests {

    @Test("칸 조회가 차 배치와 일치한다")
    func gridMatchesVehicles() {
        let board = Board.sample
        for vehicle in board.vehicles {
            for cell in vehicle.cells {
                #expect(board.vehicleID(at: cell) == vehicle.id, "\(cell)에 #\(vehicle.id)가 있어야 한다")
            }
        }
    }

    @Test("차가 덮지 않은 칸은 비어 있다")
    func emptyCellsAreEmpty() {
        let board = Board.sample
        let occupied = Set(board.vehicles.flatMap(\.cells))
        for row in 0..<Board.size {
            for col in 0..<Board.size {
                let cell = Cell(row: row, col: col)
                #expect(board.isEmpty(cell) == !occupied.contains(cell))
            }
        }
    }

    @Test("보드 밖을 물어보면 nil")
    func outsideIsNil() {
        let board = Board.sample
        #expect(board.vehicleID(at: Cell(row: -1, col: 0)) == nil)
        #expect(board.vehicleID(at: Cell(row: 0, col: Board.size)) == nil)
    }
}

@Suite("승리 판정")
struct SolvedTests {

    @Test("샘플 보드는 아직 안 풀린 상태다")
    func sampleIsUnsolved() {
        #expect(Board.sample.isSolved == false)
    }

    @Test("빨간 차가 오른쪽 벽에 닿으면 풀린 것")
    func targetAtWallIsSolved() throws {
        let board = try Board(vehicles: [
            Vehicle(id: 0, row: 2, col: 4, length: 2, orientation: .horizontal, isTarget: true)
        ])
        #expect(board.isSolved)
    }
}

@Suite("샘플 보드")
struct SampleBoardTests {

    @Test("샘플은 유효하고 차가 8대다")
    func sampleIsValid() {
        #expect(Board.sample.vehicles.count == 8)
        #expect(Board.sample.target.id == 0)
        #expect(Board.sample.exitRow == 2)
    }

    @Test("콘솔 렌더가 6줄로 나온다")
    func renders() {
        let lines = Board.sample.description.split(separator: "\n")
        #expect(lines.count == Board.size)
        print("\n" + Board.sample.description + "\n")
    }
}
