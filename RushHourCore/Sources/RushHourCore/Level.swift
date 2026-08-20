/// 손으로 쓴 레벨 텍스트를 읽다 실패한 이유들.
///
/// 오타는 반드시 나기 때문에 **어디가 틀렸는지**를 들고 있다.
/// 격자 모양이 무너지는 종류의 실수는 줄 번호로, 배치가 말이 안 되는 실수는 레벨 이름으로 짚는다.
public enum LevelError: Error, Equatable, Sendable {
    /// 이름(`# ...`) 없이 내용이 먼저 나왔다.
    case missingName(line: Int)
    case missingDifficulty(level: String)
    case unknownDifficulty(String, line: Int)
    case badRowLength(line: Int, count: Int)
    case wrongRowCount(level: String, count: Int)
    case badCharacter(Character, line: Int)
    /// 같은 글자가 한 줄로 안 이어져 있다. 꺾였거나 떨어져 있다.
    case notStraight(Character, level: String)
    /// 러시아워의 차는 2칸(승용차) 아니면 3칸(트럭)이다.
    case badLength(Character, length: Int, level: String)
    case noTarget(level: String)
    case duplicateName(String)
    /// 격자는 읽었는데 보드 규칙에 걸렸다.
    case invalidBoard(BoardError, level: String)
}

/// 퍼즐 한 판 + 사람이 부르는 이름과 등급.
///
/// **퍼즐은 사람이 만든다.** 생성기가 없는 대신 손으로 쓰기 쉬운 격자 포맷이 있고,
/// 풀리는지와 등급이 맞는지는 솔버가 테스트에서 검사한다 — 앱은 실행 중에 풀어 보지 않는다.
public struct Level: Sendable, Hashable, Identifiable {
    /// 이름이 곧 열쇠다. 진행 상황도 이 값으로 저장하기 때문에 **바꾸면 그 판의 기록이 날아간다.**
    /// 순서(번호)로 저장하지 않는 건 중간에 레벨을 끼워 넣어도 기록이 안 밀리게 하려는 것이다.
    public var id: String { name }

    public let name: String

    /// 손으로 적어 둔 등급. 솔버가 계산한 것과 어긋나면 테스트가 잡는다 —
    /// 실행할 때마다 풀어 보면 어려운 판에서 화면이 멈추기 때문에 값으로 들고 다닌다.
    public let difficulty: Solver.Difficulty

    public let board: Board

    public init(name: String, difficulty: Solver.Difficulty, board: Board) {
        self.name = name
        self.difficulty = difficulty
        self.board = board
    }
}

// MARK: - 격자 텍스트 읽기

extension Level {

    /// 빈 칸.
    static let empty: Character = "."

    /// 목표차. 러시아워 표기 그대로 X다.
    static let target: Character = "X"

    private static let nameMark: Character = "#"
    private static let difficultyKey = "난이도:"

    /// 레벨 여러 개가 담긴 텍스트를 읽는다.
    ///
    /// ```
    /// # 첫 걸음
    /// 난이도: 입문
    ///
    /// ......
    /// ......
    /// XX.A..
    /// ...A..
    /// ......
    /// ......
    /// ```
    ///
    /// 같은 글자가 이어지면 차 한 대다. 대문자만 쓰고 `X`가 목표차,
    /// `.`이 빈 칸이다. 빈 줄은 무시하니 보기 좋게 띄워도 된다.
    ///
    /// **출구 줄은 따로 안 적는다** — `X`가 놓인 줄이 곧 출구다. 적을 게 하나 줄면
    /// 격자와 어긋날 일도 없다.
    public static func parse(_ text: String) throws -> [Level] {
        var levels: [Level] = []
        var names: Set<String> = []

        var name: String?
        var difficulty: Solver.Difficulty?
        var rows: [(line: Int, text: String)] = []

        func finish() throws {
            guard let name else { return }
            guard rows.count == Board.size else {
                throw LevelError.wrongRowCount(level: name, count: rows.count)
            }
            guard let difficulty else {
                throw LevelError.missingDifficulty(level: name)
            }
            guard names.insert(name).inserted else {
                throw LevelError.duplicateName(name)
            }
            levels.append(try build(name: name, difficulty: difficulty, rows: rows))
        }

        for (offset, raw) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            let line = trimmed(raw)
            let number = offset + 1
            if line.isEmpty { continue }

            if line.first == nameMark {
                try finish()
                let title = trimmed(line.dropFirst())
                guard !title.isEmpty else { throw LevelError.missingName(line: number) }
                name = String(title)
                difficulty = nil
                rows = []
                continue
            }

            guard name != nil else { throw LevelError.missingName(line: number) }

            if line.hasPrefix(difficultyKey) {
                let label = String(trimmed(line.dropFirst(difficultyKey.count)))
                guard let parsed = Solver.Difficulty(label: label) else {
                    throw LevelError.unknownDifficulty(label, line: number)
                }
                difficulty = parsed
                continue
            }

            guard line.count == Board.size else {
                throw LevelError.badRowLength(line: number, count: line.count)
            }
            rows.append((number, String(line)))
        }
        try finish()

        return levels
    }

    /// 글자 격자를 차 목록으로. 같은 글자가 모인 칸들이 차 한 대가 된다.
    private static func build(
        name: String,
        difficulty: Solver.Difficulty,
        rows: [(line: Int, text: String)]
    ) throws -> Level {
        // 처음 나온 순서를 기억한다 — 차 번호가 곧 색이라, 순서가 흔들리면 색이 바뀐다.
        var order: [Character] = []
        var cells: [Character: [Cell]] = [:]

        for (row, line) in rows.enumerated() {
            for (col, mark) in line.text.enumerated() {
                guard mark != empty else { continue }
                guard mark.isASCII, mark.isLetter, mark.isUppercase else {
                    throw LevelError.badCharacter(mark, line: line.line)
                }
                if cells[mark] == nil { order.append(mark) }
                cells[mark, default: []].append(Cell(row: row, col: col))
            }
        }

        guard order.contains(target) else { throw LevelError.noTarget(level: name) }

        // 목표차가 0번이다. `Board.classic`과 같은 약속이고, 색을 고르는 쪽이 이걸 깔고 있다.
        var vehicles: [Vehicle] = []
        var nextID = 1

        for mark in order {
            let shape = try shape(mark, cells[mark]!, level: name)
            let isTarget = mark == target
            vehicles.append(
                Vehicle(
                    id: isTarget ? 0 : nextID,
                    row: shape.row,
                    col: shape.col,
                    length: shape.length,
                    orientation: shape.orientation,
                    isTarget: isTarget
                )
            )
            if !isTarget { nextID += 1 }
        }

        // 출구 줄은 목표차가 놓인 줄이다.
        let exitRow = vehicles.first { $0.isTarget }!.row

        do {
            return Level(
                name: name,
                difficulty: difficulty,
                board: try Board(vehicles: vehicles, exitRow: exitRow)
            )
        } catch let error as BoardError {
            throw LevelError.invalidBoard(error, level: name)
        }
    }

    /// 한 글자가 덮은 칸들이 곧은 차 한 대인지 보고, 차의 자리·길이·방향을 돌려준다.
    private static func shape(
        _ mark: Character,
        _ group: [Cell],
        level: String
    ) throws -> (row: Int, col: Int, length: Int, orientation: Orientation) {
        let rows = Set(group.map(\.row))
        let cols = Set(group.map(\.col))

        let orientation: Orientation
        if rows.count == 1, cols.count == group.count {
            orientation = .horizontal
        } else if cols.count == 1, rows.count == group.count {
            orientation = .vertical
        } else {
            throw LevelError.notStraight(mark, level: level)
        }

        // 곧기만 해선 모자란다 — `A.A`처럼 사이가 비었을 수 있다.
        let span = orientation == .horizontal
            ? cols.max()! - cols.min()! + 1
            : rows.max()! - rows.min()! + 1
        guard span == group.count else { throw LevelError.notStraight(mark, level: level) }

        guard group.count == 2 || group.count == 3 else {
            throw LevelError.badLength(mark, length: group.count, level: level)
        }

        return (rows.min()!, cols.min()!, group.count, orientation)
    }

    /// Foundation 없이 앞뒤 공백을 뗀다. Core는 순수 Swift로 남는다.
    private static func trimmed(_ text: Substring) -> Substring {
        var text = text
        while let first = text.first, first.isWhitespace { text.removeFirst() }
        while let last = text.last, last.isWhitespace { text.removeLast() }
        return text
    }
}

// MARK: - 격자 텍스트 쓰기

extension Level {

    /// 이 레벨을 다시 격자 텍스트로. 다시 읽으면 같은 보드가 나온다.
    ///
    /// 글자는 원래 쓴 것이 아니라 차 번호 순서로 새로 붙인다 — 읽을 때 글자는 "어느 칸이 한 대인가"만
    /// 정하고 버려지기 때문이다. 손으로 쓴 판을 정리하거나 콘솔에서 확인할 때 쓴다.
    public var text: String {
        // X는 목표차 몫이라 빼 둔다.
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWYZ")
        var grid = Array(repeating: Array(repeating: Level.empty, count: Board.size), count: Board.size)

        for vehicle in board.vehicles {
            let mark = vehicle.isTarget ? Level.target : alphabet[(vehicle.id - 1) % alphabet.count]
            for cell in vehicle.cells {
                grid[cell.row][cell.col] = mark
            }
        }

        let lines = ["# \(name)", "난이도: \(difficulty.label)", ""]
            + grid.map { String($0) }
        return lines.joined(separator: "\n")
    }
}
