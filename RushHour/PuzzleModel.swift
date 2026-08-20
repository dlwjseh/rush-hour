import Observation
import RushHourCore

/// 진행 중인 한 판을 SwiftUI에 물려 주는 껍데기.
///
/// `Game`은 값 타입이고 `Observation`을 import하지 않는다 — SwiftUI 의존성이 Core로 새어
/// 들어가지 않게 일부러 그렇게 뒀다. 그 껍데기가 여기고, **규칙은 한 줄도 여기 없다.**
///
/// 여기가 더 들고 있는 건 규칙이 아니라 **국면**이다. `Board.isSolved`는 목표차가 끝 칸에
/// 닿았는지만 안다 — 그 뒤로 차가 빠져나가고 카드가 올라오는 시간은 화면의 사정이라 Core에 없다.
@Observable
@MainActor
final class PuzzleModel {

    /// 한 판이 지나가는 세 국면.
    enum Phase: Equatable {
        case playing
        /// 목표차가 출구 밖으로 굴러 나가는 중. 이 동안은 아무것도 안 받는다.
        case escaping
        /// 차가 다 나갔다. 카드가 올라와 있다.
        case cleared
    }

    /// 목표차가 출구 밖으로 나가는 데 걸리는 시간.
    ///
    /// **`BoardScene`이 차를 미는 시간과 같은 값이어야 한다.** 카드는 차가 다 나간 뒤에 떠야 하는데,
    /// 그 타이밍을 아는 곳이 둘로 갈리면 조용히 어긋난다 — 그래서 한 곳에 두고 씬이 읽어 간다.
    static let escapeDuration: Double = 0.55

    /// 지금 푸는 판. 이름과 등급이 화면에 뜨고, 이름이 진행 상황의 열쇠이기도 하다.
    let level: Level

    private(set) var game: Game
    private(set) var phase: Phase = .playing

    /// 풀린 순간 한 번 부른다. **연출이 끝나기 전에 부른다** — 판을 깬 건 목표차가 끝 칸에
    /// 닿은 그때지, 차가 화면 밖으로 나간 뒤가 아니다. 도중에 앱이 꺼져도 기록이 남는다.
    private let onSolved: (Level) -> Void

    /// 대기 중인 카드 예약. 리셋이 끼어들면 취소해야 한다.
    private var escape: Task<Void, Never>?

    init(level: Level, onSolved: @escaping (Level) -> Void = { _ in }) {
        self.level = level
        self.onSolved = onSolved
        game = Game(board: level.board)
    }

    var board: Board { game.board }

    /// 손이 닿는 상태인가. 탈출 연출 중과 클리어 뒤에는 차가 안 잡힌다.
    var acceptsInput: Bool { phase == .playing }

    var canUndo: Bool { phase == .playing && game.canUndo }

    /// 처음부터 다시 할 수 있는가. 아직 한 수도 안 뒀으면 되돌릴 판이 없다.
    var canReset: Bool { phase == .playing && game.canUndo }

    /// 한 수 둔다. 이 수로 풀렸으면 곧바로 탈출 국면으로 넘어간다.
    ///
    /// 드래그는 `Board.movementRange`가 준 범위 안에 갇혀 있어서 여기까지 온 수는 이미 둘 수 있다.
    func play(_ move: Move) {
        guard phase == .playing else { return }
        try? game.play(move)
        guard game.isSolved else { return }

        onSolved(level)
        phase = .escaping
        escape = Task {
            try? await Task.sleep(for: .seconds(Self.escapeDuration))
            guard !Task.isCancelled else { return }
            phase = .cleared
        }
    }

    /// 마지막 수를 물린다. 되돌린 수도 판에 남지 않는다 — 이 게임은 수를 세지 않는다.
    func undo() {
        guard phase == .playing else { return }
        game.undo()
    }

    /// 처음 배치로.
    func reset() {
        escape?.cancel()
        escape = nil
        game.reset()
        phase = .playing
    }
}
