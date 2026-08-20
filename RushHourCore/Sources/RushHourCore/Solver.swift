/// 보드를 푸는 사람.
///
/// 너비 우선 탐색이다. 러시아워는 상태 공간이 작고(6×6에서 보통 수만~수십만) 모든 수의 비용이 같아서
/// A*의 휴리스틱을 얹을 이유가 없다 — BFS가 찾은 답이 곧 최단이다.
///
/// **러시아워에는 막다른 길이 없다.** 모든 수는 되돌릴 수 있어서 도달 가능한 배치들이 하나로 이어져 있다.
/// 그래서 "여기서부터는 못 푼다"는 상태가 존재하지 않고, 풀림 검증은 목표에 닿는지만 보면 된다.
public enum Solver {

    /// 탐색 도중 만든 배치 하나. 답을 되짚으려고 부모를 들고 있다.
    private struct Node {
        let board: Board
        /// `nodes` 배열에서의 부모 위치. 출발점은 -1.
        let parent: Int
        /// 부모에서 여기로 오는 데 둔 수. 출발점은 nil.
        let move: Move?
    }

    /// 탐색 결과.
    public struct Analysis: Sendable, Hashable {
        /// 최단 풀이. 못 풀면 nil, 이미 풀린 보드면 빈 배열.
        public let solution: [Move]?
        /// 탐색하며 만나 본 서로 다른 배치의 수. 퍼즐이 얼마나 넓은지를 보여준다.
        public let exploredStates: Int
        /// `limit`에 걸려 중간에 끊겼는지. true면 `solution == nil`을 "못 푼다"로 읽으면 안 된다.
        public let didHitLimit: Bool

        public var isSolvable: Bool { solution != nil }

        /// 최단 몇 수. 못 풀면 nil.
        public var minimumMoves: Int? { solution?.count }

        public var difficulty: Difficulty? {
            minimumMoves.map(Difficulty.init(minimumMoves:))
        }
    }

    /// 난이도 등급.
    ///
    /// 경계는 ThinkFun 정식 카드 40장의 등급별 수 분포를 대충 따랐다.
    /// **최단 수 하나만 보는 첫 번째 근사치다** — 같은 12수라도 갈림길이 많으면 훨씬 어렵다.
    /// 7단계에서 실제 레벨을 만들며 다듬는다.
    public enum Difficulty: Sendable, Hashable, Comparable, CaseIterable {
        case beginner
        case intermediate
        case advanced
        case expert

        public init(minimumMoves: Int) {
            switch minimumMoves {
            case ..<10:  self = .beginner
            case ..<18:  self = .intermediate
            case ..<28:  self = .advanced
            default:     self = .expert
            }
        }

        public var label: String {
            switch self {
            case .beginner:     "입문"
            case .intermediate: "보통"
            case .advanced:     "어려움"
            case .expert:       "전문가"
            }
        }

        /// 레벨 텍스트에 적힌 등급을 되읽는다. 사람이 쓰는 말이 그대로 열쇠다.
        public init?(label: String) {
            guard let match = Self.allCases.first(where: { $0.label == label }) else { return nil }
            self = match
        }
    }

    // MARK: - 푸는 법

    /// 최단 풀이. 못 풀면 nil, 이미 풀린 보드면 빈 배열.
    public static func solve(_ board: Board, limit: Int = 500_000) -> [Move]? {
        analyze(board, limit: limit).solution
    }

    /// 풀 수 있는지만. 7단계에서 레벨을 걸러낼 때 쓴다.
    public static func isSolvable(_ board: Board, limit: Int = 500_000) -> Bool {
        analyze(board, limit: limit).isSolvable
    }

    /// 지금 배치에서 최단 풀이로 가는 다음 한 수. 힌트 기능이 이걸 쓴다.
    public static func hint(for board: Board, limit: Int = 500_000) -> Move? {
        solve(board, limit: limit)?.first
    }

    /// 풀이와 함께 난이도까지.
    ///
    /// - Parameter limit: 만들어 볼 배치 수의 상한. 병적인 입력에서 메모리를 다 먹는 걸 막는 안전장치다.
    ///   정상적인 6×6 러시아워는 여기 걸릴 일이 없다.
    public static func analyze(_ board: Board, limit: Int = 500_000) -> Analysis {
        if board.isSolved {
            return Analysis(solution: [], exploredStates: 1, didHitLimit: false)
        }

        var nodes = [Node(board: board, parent: -1, move: nil)]
        var seen: Set<UInt64> = [board.stateKey]
        var head = 0

        while head < nodes.count {
            let board = nodes[head].board

            for move in board.legalMoves {
                let next = board.movedUnchecked(move)
                guard seen.insert(next.stateKey).inserted else { continue }

                nodes.append(Node(board: next, parent: head, move: move))

                // 만들자마자 확인한다. BFS라 처음 닿은 순간이 최단이다.
                if next.isSolved {
                    return Analysis(
                        solution: path(to: nodes.count - 1, in: nodes),
                        exploredStates: seen.count,
                        didHitLimit: false
                    )
                }
                if nodes.count >= limit {
                    return Analysis(solution: nil, exploredStates: seen.count, didHitLimit: true)
                }
            }
            head += 1
        }

        // 다 뒤졌는데 목표가 없다 — 정말 못 푸는 보드다.
        return Analysis(solution: nil, exploredStates: seen.count, didHitLimit: false)
    }

    /// 부모를 거슬러 올라가 출발점부터의 수 목록을 만든다.
    private static func path(to index: Int, in nodes: [Node]) -> [Move] {
        var moves: [Move] = []
        var cursor = index
        while let move = nodes[cursor].move {
            moves.append(move)
            cursor = nodes[cursor].parent
        }
        return moves.reversed()
    }
}
