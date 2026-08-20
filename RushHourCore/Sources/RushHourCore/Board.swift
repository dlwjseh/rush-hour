/// 보드를 만들 수 없는 이유들. 실패를 조용히 넘기지 않으려고 전부 구분해둔다.
public enum BoardError: Error, Equatable, Sendable {
    case duplicateID(Int)
    case invalidLength(vehicleID: Int, length: Int)
    case outOfBounds(vehicleID: Int)
    case overlap(Cell, vehicleID: Int, existingID: Int)
    case noTarget
    case multipleTargets
    case targetMustBeHorizontal
    case targetMustBeOnExitRow(exitRow: Int)
}

/// 러시아워 보드 한 판. 값 타입이라 한 수 두면 새 보드가 나온다.
///
/// 이동 규칙과 승리 판정은 다음 단계에서 붙인다. 지금은 "올바른 배치인가"만 책임진다.
public struct Board: Sendable, Hashable {

    /// 러시아워는 항상 6×6이다.
    public static let size = 6

    /// 출구가 뚫려 있는 행. 오른쪽 벽에 있다.
    public let exitRow: Int

    public private(set) var vehicles: [Vehicle]

    /// 칸마다 어떤 차가 있는지. 없으면 nil. 인덱스는 `row * size + col`.
    /// 탐색에서 칸 조회가 가장 잦아서 매번 계산하지 않고 들고 다닌다.
    public private(set) var grid: [Int?]

    public init(vehicles: [Vehicle], exitRow: Int = 2) throws {
        self.exitRow = exitRow
        self.vehicles = vehicles
        self.grid = Array(repeating: nil, count: Board.size * Board.size)

        var seenIDs = Set<Int>()
        var targetCount = 0

        for vehicle in vehicles {
            guard seenIDs.insert(vehicle.id).inserted else {
                throw BoardError.duplicateID(vehicle.id)
            }
            guard vehicle.length >= 2, vehicle.length <= Board.size else {
                throw BoardError.invalidLength(vehicleID: vehicle.id, length: vehicle.length)
            }
            guard vehicle.row >= 0, vehicle.col >= 0,
                  vehicle.maxRow < Board.size, vehicle.maxCol < Board.size else {
                throw BoardError.outOfBounds(vehicleID: vehicle.id)
            }

            if vehicle.isTarget {
                targetCount += 1
                guard vehicle.orientation == .horizontal else {
                    throw BoardError.targetMustBeHorizontal
                }
                guard vehicle.row == exitRow else {
                    throw BoardError.targetMustBeOnExitRow(exitRow: exitRow)
                }
            }

            for cell in vehicle.cells {
                let index = cell.row * Board.size + cell.col
                if let existing = grid[index] {
                    throw BoardError.overlap(cell, vehicleID: vehicle.id, existingID: existing)
                }
                grid[index] = vehicle.id
            }
        }

        guard targetCount > 0 else { throw BoardError.noTarget }
        guard targetCount == 1 else { throw BoardError.multipleTargets }
    }

    // MARK: - 조회

    public func vehicleID(at cell: Cell) -> Int? {
        guard cell.row >= 0, cell.col >= 0,
              cell.row < Board.size, cell.col < Board.size else { return nil }
        return grid[cell.row * Board.size + cell.col]
    }

    /// 보드 안의 칸인지. 보드 밖은 "빈 칸"이 아니라 아예 칸이 아니다.
    public func contains(_ cell: Cell) -> Bool {
        cell.row >= 0 && cell.col >= 0 && cell.row < Board.size && cell.col < Board.size
    }

    /// 보드 안에 있으면서 아무 차도 없는 칸.
    public func isEmpty(_ cell: Cell) -> Bool {
        contains(cell) && grid[cell.row * Board.size + cell.col] == nil
    }

    public func vehicle(id: Int) -> Vehicle? {
        vehicles.first { $0.id == id }
    }

    /// 출구로 빼내야 하는 빨간 차. 생성자가 존재를 보장한다.
    public var target: Vehicle {
        vehicles.first { $0.isTarget }!
    }

    /// 빨간 차가 오른쪽 벽에 닿았으면 풀린 것으로 본다.
    public var isSolved: Bool {
        target.maxCol == Board.size - 1
    }

    // MARK: - 변경

    /// 차 하나를 옮기면서 `vehicles`와 `grid`를 **함께** 갱신한다.
    ///
    /// `grid`는 `vehicles`를 베껴 둔 것이라, 둘이 어긋나면 오류 없이 조용히 틀린 답이 나온다.
    /// 그래서 두 배열을 건드리는 코드는 이 함수 하나뿐이고 setter는 밖으로 열지 않는다.
    ///
    /// 갈 수 있는 수인지는 검사하지 **않는다** — 호출하는 쪽(`apply(_:)`)의 책임이다.
    mutating func relocate(vehicleAt index: Int, by steps: Int) {
        let before = vehicles[index]
        let after = before.moved(by: steps)

        for cell in before.cells {
            grid[cell.row * Board.size + cell.col] = nil
        }
        for cell in after.cells {
            grid[cell.row * Board.size + cell.col] = after.id
        }
        vehicles[index] = after
    }
}

// MARK: - 콘솔 확인용

extension Board: CustomStringConvertible {
    /// 터미널에서 눈으로 보기 위한 렌더. 빨간 차는 `##`, 빈 칸은 `·`.
    public var description: String {
        var lines: [String] = []
        let targetID = target.id

        for row in 0..<Board.size {
            var line = "|"
            for col in 0..<Board.size {
                switch grid[row * Board.size + col] {
                case .none:
                    line += " ·"
                case .some(targetID):
                    line += " #"
                case .some(let id):
                    // 0~9는 숫자, 그 이상은 알파벳으로
                    line += id < 10 ? " \(id)" : " \(Character(UnicodeScalar(87 + id)!))"
                }
            }
            line += row == exitRow ? "  ▸ 출구" : " |"
            lines.append(line)
        }
        return lines.joined(separator: "\n")
    }
}

// MARK: - 샘플

extension Board {
    /// 실제 퍼즐다운 배치. ThinkFun 러시아워 정식 카드 1번을 옮긴 것이다.
    ///
    /// 정답 수가 밖에 알려져 있는 보드라 **솔버를 독립적으로 검증하는 데 쓴다** —
    /// 내가 짠 탐색이 내가 만든 보드에서 내놓은 답은 스스로를 증명하지 못한다.
    ///
    /// ```
    /// A A · · · O
    /// P · · Q · O
    /// P X X Q · O   ▸ 출구
    /// P · · Q · ·
    /// B · · · C C
    /// B · R R R ·
    /// ```
    public static let classic: Board = {
        try! Board(vehicles: [
            Vehicle(id: 0, row: 2, col: 1, length: 2, orientation: .horizontal, isTarget: true), // X
            Vehicle(id: 1, row: 0, col: 0, length: 2, orientation: .horizontal),                 // A
            Vehicle(id: 2, row: 0, col: 5, length: 3, orientation: .vertical),                   // O
            Vehicle(id: 3, row: 1, col: 0, length: 3, orientation: .vertical),                   // P
            Vehicle(id: 4, row: 1, col: 3, length: 3, orientation: .vertical),                   // Q
            Vehicle(id: 5, row: 4, col: 0, length: 2, orientation: .vertical),                   // B
            Vehicle(id: 6, row: 4, col: 4, length: 2, orientation: .horizontal),                 // C
            Vehicle(id: 7, row: 5, col: 2, length: 3, orientation: .horizontal)                  // R
        ])
    }()

    /// 아트 디렉션 시안에 썼던 그 배치. 2수면 풀리는 얕은 보드라 퍼즐이 아니라 **테스트용**이다.
    /// 손으로 검산이 되기 때문에 그대로 남겨둔다. 화면에 띄울 보드는 `classic`을 쓴다.
    public static let sample: Board = {
        // 컴파일 타임에 고정된 값이고 테스트가 유효성을 지킨다.
        try! Board(vehicles: [
            Vehicle(id: 0, row: 2, col: 1, length: 2, orientation: .horizontal, isTarget: true),
            Vehicle(id: 1, row: 0, col: 0, length: 3, orientation: .vertical),
            Vehicle(id: 2, row: 0, col: 2, length: 2, orientation: .horizontal),
            Vehicle(id: 3, row: 1, col: 3, length: 2, orientation: .horizontal),
            Vehicle(id: 4, row: 2, col: 5, length: 3, orientation: .vertical),
            Vehicle(id: 5, row: 3, col: 2, length: 2, orientation: .vertical),
            Vehicle(id: 6, row: 3, col: 4, length: 2, orientation: .vertical),
            Vehicle(id: 7, row: 5, col: 1, length: 2, orientation: .horizontal)
        ])
    }()
}
