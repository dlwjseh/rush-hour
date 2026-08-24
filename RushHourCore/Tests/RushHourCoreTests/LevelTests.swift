import Testing
@testable import RushHourCore

@Suite("레벨 · 격자 읽기")
struct LevelParsingTests {

    static let 한판 = """
        # 첫 걸음
        난이도: 입문

        ......
        ......
        XX.A..
        ...A..
        ......
        ......
        """

    @Test("이름과 등급을 읽는다")
    func 머리말() throws {
        let level = try #require(try Level.parse(Self.한판).first)
        #expect(level.name == "첫 걸음")
        #expect(level.difficulty == .beginner)
    }

    @Test("같은 글자가 이어지면 차 한 대다")
    func 글자가_차가_된다() throws {
        let level = try #require(try Level.parse(Self.한판).first)
        #expect(level.board.vehicles.count == 2)

        let 세로차 = try #require(level.board.vehicles.first { !$0.isTarget })
        #expect(세로차.orientation == .vertical)
        #expect(세로차.length == 2)
        #expect(세로차.row == 2)
        #expect(세로차.col == 3)
    }

    @Test("X가 목표차이고 그 줄이 출구다")
    func 출구줄은_X가_정한다() throws {
        let level = try #require(try Level.parse(Self.한판).first)
        #expect(level.board.target.isTarget)
        #expect(level.board.target.row == 2)
        #expect(level.board.exitRow == 2)
    }

    /// 출구 줄을 따로 안 적는 덕에 아래쪽에 뚫린 판도 그냥 써진다.
    @Test("X가 다른 줄에 있으면 출구도 따라간다")
    func 출구줄이_따라온다() throws {
        let level = try #require(try Level.parse("""
            # 아래로
            난이도: 입문

            ......
            ......
            ......
            XX.A..
            ...A..
            ......
            """).first)
        #expect(level.board.exitRow == 3)
    }

    @Test("목표차가 0번이다 — 색이 이 번호를 깔고 있다")
    func 목표차는_0번() throws {
        let level = try #require(try Level.parse(Self.한판).first)
        #expect(level.board.target.id == 0)
        #expect(level.board.vehicles.allSatisfy { $0.isTarget || $0.id > 0 })
    }

    @Test("빈 줄은 무시한다")
    func 빈_줄은_무시() throws {
        let levels = try Level.parse("\n\n" + Self.한판 + "\n\n")
        #expect(levels.count == 1)
    }

    @Test("여러 판을 이어 쓴다")
    func 여러_판() throws {
        let levels = try Level.parse(Self.한판 + "\n\n" + Self.한판.replacingName(with: "둘째 판"))
        #expect(levels.map(\.name) == ["첫 걸음", "둘째 판"])
    }

    @Test("판을 다시 격자로 써서 읽으면 같은 보드다")
    func 왕복() throws {
        for level in LevelCatalog.all {
            let 다시 = try #require(try Level.parse(level.text).first)
            #expect(다시.board == level.board)
            #expect(다시.name == level.name)
            #expect(다시.difficulty == level.difficulty)
        }
    }
}

@Suite("레벨 · 긴급차")
struct LevelSpecialTests {

    static let 긴급차판 = """
        # 출동
        난이도: 입문
        특수차: A=소방차, B=경찰차, C=구급차

        ..A.C.
        ..A.C.
        XXA.C.
        BB....
        ......
        ......
        """

    /// 칸으로 차를 찾는다. 차 번호는 글자가 처음 나온 순서라 알파벳 순서와 다르다 —
    /// 번호로 찾으면 격자를 조금만 고쳐도 테스트가 엉뚱한 차를 본다.
    private static func 차(at cell: Cell, in board: Board) throws -> Vehicle {
        let id = try #require(board.vehicleID(at: cell))
        return try #require(board.vehicle(id: id))
    }

    @Test("특수차 줄이 종류를 매긴다")
    func 종류를_읽는다() throws {
        let board = try #require(try Level.parse(Self.긴급차판).first).board
        #expect(try Self.차(at: Cell(row: 0, col: 2), in: board).kind == .fire)
        #expect(try Self.차(at: Cell(row: 3, col: 0), in: board).kind == .police)
        #expect(try Self.차(at: Cell(row: 0, col: 4), in: board).kind == .ambulance)
    }

    /// 안 적으면 예전과 한 글자도 다르지 않게 읽혀야 한다.
    @Test("특수차 줄이 없으면 전부 일반 차다")
    func 안_적으면_일반차() throws {
        let 긴급차가_있는_판 = LevelCatalog.all
            .filter { $0.board.vehicles.contains { $0.kind != .regular } }
            .map(\.name)

        #expect(Set(긴급차가_있는_판) == ["도미노", "앞차부터", "퇴근길"])
    }

    /// **판당 소방차는 한 대까지다.** 소방차를 목표차와 갈라 주는 건 색이 아니라 사다리인데,
    /// 빨간 사다리 차가 여럿이면 사다리가 특징이 아니라 배경이 되어 그 구분이 무너진다.
    /// (`Diorama.cherry` 주석에 같은 규칙을 적어 뒀다.)
    @Test("판당 소방차는 한 대까지다", arguments: LevelCatalog.all)
    func 소방차는_한_대(_ level: Level) {
        let 소방차 = level.board.vehicles.count { $0.kind == .fire }
        #expect(소방차 <= 1, "\(level.name)에 소방차가 \(소방차)대 있다")
    }

    /// **규칙은 종류를 안 본다.** 종류만 다른 두 판의 최단 수가 같아야 한다.
    @Test("종류를 매겨도 최단 수가 그대로다")
    func 규칙에_영향이_없다() throws {
        let 긴급 = try #require(try Level.parse(Self.긴급차판).first)
        let 일반 = try #require(
            try Level.parse(
                Self.긴급차판
                    .split(separator: "\n", omittingEmptySubsequences: false)
                    .filter { !$0.hasPrefix("특수차:") }
                    .joined(separator: "\n")
            ).first
        )
        #expect(Solver.analyze(긴급.board).minimumMoves == Solver.analyze(일반.board).minimumMoves)
    }

    @Test("종류까지 왕복한다")
    func 왕복() throws {
        let level = try #require(try Level.parse(Self.긴급차판).first)
        let 다시 = try #require(try Level.parse(level.text).first)
        #expect(다시.board == level.board)
        #expect(다시.board.vehicles.map(\.kind) == level.board.vehicles.map(\.kind))
    }

    @Test("차를 밀어도 종류가 따라간다")
    func 밀어도_남는다() throws {
        let level = try #require(try Level.parse(Self.긴급차판).first)
        let 경찰차 = try Self.차(at: Cell(row: 3, col: 0), in: level.board)

        var game = Game(board: level.board)
        try game.play(Move(vehicleID: 경찰차.id, steps: 3))
        #expect(game.board.vehicle(id: 경찰차.id)?.kind == .police)
    }

    @Test("모르는 종류면 던진다")
    func 모르는_종류() {
        #expect(throws: LevelError.unknownVehicleKind("견인차", line: 3)) {
            try Level.parse("""
                # 판
                난이도: 입문
                특수차: A=견인차
                """)
        }
    }

    @Test("등호가 없으면 던진다")
    func 꼴이_틀렸다() {
        #expect(throws: LevelError.badSpecialEntry("A 소방차", line: 3)) {
            try Level.parse("""
                # 판
                난이도: 입문
                특수차: A 소방차
                """)
        }
    }

    @Test("같은 글자에 두 번 매기면 던진다")
    func 두_번_매김() {
        #expect(throws: LevelError.duplicateSpecial("A", line: 3)) {
            try Level.parse("""
                # 판
                난이도: 입문
                특수차: A=소방차, A=경찰차
                """)
        }
    }

    /// 판을 고치다 글자가 바뀌면 긴급차가 소리 없이 사라진다. 그걸 막는다.
    @Test("격자에 없는 글자를 가리키면 던진다")
    func 없는_글자() {
        #expect(throws: LevelError.unknownSpecialMark("Z", level: "판")) {
            try Level.parse("""
                # 판
                난이도: 입문
                특수차: Z=소방차

                ......
                ......
                XX.A..
                ...A..
                ......
                ......
                """)
        }
    }

    @Test("목표차에는 종류를 못 매긴다")
    func 목표차는_안_된다() {
        #expect(throws: LevelError.specialOnTarget(level: "판")) {
            try Level.parse("""
                # 판
                난이도: 입문
                특수차: X=경찰차

                ......
                ......
                XX.A..
                ...A..
                ......
                ......
                """)
        }
    }

    @Test("칸 수가 안 맞으면 던진다 — 소방차는 3칸이다")
    func 길이가_안_맞다() {
        #expect(throws: LevelError.specialLengthMismatch("A", kind: .fire, length: 2, level: "판")) {
            try Level.parse("""
                # 판
                난이도: 입문
                특수차: A=소방차

                ......
                ......
                XX.A..
                ...A..
                ......
                ......
                """)
        }
    }

    @Test("칸 수가 안 맞으면 던진다 — 경찰차는 2칸이다")
    func 경찰차_길이() {
        #expect(throws: LevelError.specialLengthMismatch("A", kind: .police, length: 3, level: "판")) {
            try Level.parse("""
                # 판
                난이도: 입문
                특수차: A=경찰차

                ...A..
                ...A..
                XX.A..
                ......
                ......
                ......
                """)
        }
    }
}

@Suite("레벨 · 잘못 쓴 판")
struct LevelErrorTests {

    @Test("이름 없이 격자가 먼저 나오면 던진다")
    func 이름이_없다() {
        #expect(throws: LevelError.missingName(line: 1)) {
            try Level.parse("XX.A..")
        }
    }

    @Test("등급을 안 적으면 던진다")
    func 등급이_없다() {
        #expect(throws: LevelError.missingDifficulty(level: "이름만")) {
            try Level.parse("""
                # 이름만
                ......
                ......
                XX.A..
                ...A..
                ......
                ......
                """)
        }
    }

    @Test("모르는 등급이면 던진다")
    func 모르는_등급() {
        #expect(throws: LevelError.unknownDifficulty("아주어려움", line: 2)) {
            try Level.parse("""
                # 판
                난이도: 아주어려움
                """)
        }
    }

    @Test("줄 길이가 다르면 던진다")
    func 줄이_짧다() {
        #expect(throws: LevelError.badRowLength(line: 3, count: 5)) {
            try Level.parse("""
                # 판
                난이도: 입문
                .....
                """)
        }
    }

    @Test("줄 수가 모자라면 던진다")
    func 줄이_모자라다() {
        #expect(throws: LevelError.wrongRowCount(level: "판", count: 2)) {
            try Level.parse("""
                # 판
                난이도: 입문
                ......
                XX....
                """)
        }
    }

    /// 이게 이 포맷의 값어치다 — 꺾인 차는 눈으로도 보이고 파서도 잡는다.
    @Test("같은 글자가 꺾여 있으면 던진다")
    func 꺾인_차() {
        #expect(throws: LevelError.notStraight("A", level: "판")) {
            try Level.parse("""
                # 판
                난이도: 입문
                AA....
                A.....
                XX....
                ......
                ......
                ......
                """)
        }
    }

    @Test("같은 글자가 떨어져 있으면 던진다")
    func 떨어진_차() {
        #expect(throws: LevelError.notStraight("A", level: "판")) {
            try Level.parse("""
                # 판
                난이도: 입문
                A.A...
                ......
                XX....
                ......
                ......
                ......
                """)
        }
    }

    @Test("한 칸짜리 차는 없다")
    func 한_칸짜리() {
        #expect(throws: LevelError.badLength("A", length: 1, level: "판")) {
            try Level.parse("""
                # 판
                난이도: 입문
                A.....
                ......
                XX....
                ......
                ......
                ......
                """)
        }
    }

    @Test("X가 없으면 던진다")
    func 목표차가_없다() {
        #expect(throws: LevelError.noTarget(level: "판")) {
            try Level.parse("""
                # 판
                난이도: 입문
                AA....
                ......
                ......
                ......
                ......
                ......
                """)
        }
    }

    @Test("X가 세로면 보드가 거른다")
    func 세로_목표차() {
        #expect(throws: LevelError.invalidBoard(.targetMustBeHorizontal, level: "판")) {
            try Level.parse("""
                # 판
                난이도: 입문
                X.....
                X.....
                ......
                ......
                ......
                ......
                """)
        }
    }

    @Test("이름이 겹치면 던진다 — 이름이 진행 상황의 열쇠다")
    func 이름이_겹친다() {
        #expect(throws: LevelError.duplicateName("판")) {
            try Level.parse("""
                # 판
                난이도: 입문
                ......
                ......
                XX.A..
                ...A..
                ......
                ......

                # 판
                난이도: 입문
                ......
                ......
                XX.A..
                ...A..
                ......
                ......
                """)
        }
    }
}

@Suite("레벨 · 목록")
struct LevelCatalogTests {

    @Test("모두 읽힌다")
    func 읽힌다() {
        #expect(LevelCatalog.all.count == 12)
    }

    @Test("이름이 겹치지 않는다")
    func 이름이_다르다() {
        #expect(Set(LevelCatalog.all.map(\.name)).count == LevelCatalog.all.count)
    }

    /// **모든 판은 풀려야 한다.** 이걸 사람이 눈으로 확인할 방법은 없다 — 솔버가 유일한 검증이다.
    @Test("모든 판이 풀린다", arguments: LevelCatalog.all)
    func 풀린다(_ level: Level) throws {
        let analysis = Solver.analyze(level.board)
        #expect(!analysis.didHitLimit, "\(level.name): 탐색 상한에 걸렸다")

        let solution = try #require(analysis.solution, "\(level.name): 못 푸는 판이다")

        // 솔버가 답이라고 한 걸 실제로 두어 본다. 두어지지 않으면 답이 아니다.
        var game = Game(board: level.board)
        for move in solution {
            try game.play(move)
        }
        #expect(game.isSolved)
    }

    /// 적어 둔 등급이 솔버가 잰 것과 같아야 한다. 어긋나면 여기서 맞는 값을 알려 준다.
    @Test("적어 둔 등급이 맞다", arguments: LevelCatalog.all)
    func 등급이_맞다(_ level: Level) throws {
        let analysis = Solver.analyze(level.board)
        let 잰것 = try #require(analysis.difficulty)
        #expect(
            level.difficulty == 잰것,
            """
            \(level.name): 적힌 등급은 \(level.difficulty.label)인데 \
            최단 \(analysis.minimumMoves!)수라 \(잰것.label)이다
            """
        )
    }

    /// 순서가 곧 진행 순서라 뒤로 갈수록 어려워야 한다.
    /// 같은 수가 이어지는 건 괜찮지만 뒤 판이 더 쉬우면 순서가 잘못된 것이다.
    @Test("뒤로 갈수록 어렵다")
    func 순서가_맞다() throws {
        let 수 = LevelCatalog.all.map { Solver.analyze($0.board).minimumMoves }
        for (index, pair) in zip(수, 수.dropFirst()).enumerated() {
            let (앞, 뒤) = pair
            let 앞수 = try #require(앞)
            let 뒤수 = try #require(뒤)
            #expect(
                앞수 <= 뒤수,
                "\(LevelCatalog.all[index].name)(\(앞수)수)이 다음 판(\(뒤수)수)보다 어렵다"
            )
        }
    }

    @Test("이름으로 찾는다")
    func 이름으로_찾기() {
        #expect(LevelCatalog.level(named: "첫 걸음")?.name == "첫 걸음")
        #expect(LevelCatalog.level(named: "없는 판") == nil)
    }
}

// MARK: - 거들기

private extension String {
    /// 테스트에서 같은 격자를 이름만 바꿔 다시 쓸 때.
    func replacingName(with name: String) -> String {
        split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.hasPrefix("#") ? "# \(name)" : String($0) }
            .joined(separator: "\n")
    }
}
