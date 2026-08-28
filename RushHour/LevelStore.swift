import Foundation
import Observation
import RushHourCore

/// 어느 판까지 왔는지를 들고 있는 곳. 목록 화면과 진행 중인 판이 여기서 나온다.
///
/// **깬 판을 번호가 아니라 이름으로 저장한다.** 중간에 판을 하나 끼워 넣어도 기록이 밀리지 않게
/// 하려는 것이다 — 번호로 저장하면 새 판을 넣는 순간 다른 판들이 깬 것으로 바뀐다.
/// 대신 **판 이름을 바꾸면 그 판의 기록은 날아간다.**
@Observable
@MainActor
final class LevelStore {

    /// 순서가 곧 진행 순서다. 목록의 유효성은 Core 테스트가 지킨다.
    let levels: [Level] = LevelCatalog.all

    private(set) var cleared: Set<String>

    /// 지금 펼쳐 놓은 판. nil이면 목록 화면이다.
    private(set) var current: PuzzleModel?

    /// 마지막으로 열었던 판. **닫아도 안 지운다** — 목록으로 돌아왔을 때 방금 하던 판에
    /// 그대로 걸리게 하려는 값이라, `current`처럼 화면이 바뀌는 순간 비우면 못 쓴다.
    private(set) var lastOpened: Level?

    private let defaults: UserDefaults
    private static let storageKey = "clearedLevels"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        cleared = Set(defaults.stringArray(forKey: Self.storageKey) ?? [])
    }

    // MARK: - 진행

    func isCleared(_ level: Level) -> Bool { cleared.contains(level.name) }

    /// **판을 잠그지 않는다.** 열두 판 아무거나 언제든 열 수 있다 —
    /// 진행 기록은 "어디까지 왔나"를 보여주는 데까지만 쓰고, 뭘 막는 데는 쓰지 않는다.
    /// 순서(`levels`)는 여전히 난이도 순서라 처음 하는 사람은 앞에서부터 하게 된다.

    /// 다음에 할 판. 안 깬 것 중 제일 앞이고, 다 깼으면 nil이다.
    /// 막는 데 쓰지 않고, 목록에 들어올 때 어느 카드에 놓을지 정하는 데만 쓴다.
    var upNext: Level? {
        levels.first { !isCleared($0) }
    }

    var allCleared: Bool { upNext == nil }

    /// 이 판 바로 다음 순서의 판. 마지막 판이면 nil이다.
    ///
    /// **`upNext`와 다른 값이다.** `upNext`는 "안 깬 것 중 제일 앞"이라 목록에 들어올 때
    /// 어디에 놓을지를 정하고, 이건 그냥 **순서상 다음**이라 판을 깨고 이어서 할 때 쓴다 —
    /// 깬 판을 다시 하고 나서 `upNext`로 넘기면 한참 앞으로 되돌아가 버린다.
    func next(after level: Level) -> Level? {
        guard let index = levels.firstIndex(where: { $0.id == level.id }) else { return nil }
        return levels.indices.contains(index + 1) ? levels[index + 1] : nil
    }

    // MARK: - 판 열고 닫기

    func open(_ level: Level) {
        lastOpened = level
        current = PuzzleModel(level: level) { [weak self] solved in
            self?.record(solved)
        }
    }

    func closeLevel() {
        current = nil
    }

    /// 깬 것으로 적고 곧바로 저장한다.
    private func record(_ level: Level) {
        guard cleared.insert(level.name).inserted else { return }
        defaults.set(Array(cleared), forKey: Self.storageKey)
    }

    // MARK: - 지우기

    /// 진행 상황을 통째로 지운다. 8단계 설정 화면이 이걸 부른다.
    func resetProgress() {
        cleared = []
        defaults.removeObject(forKey: Self.storageKey)
    }
}
