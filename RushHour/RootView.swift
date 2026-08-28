import SwiftUI
import RushHourCore

/// 화면 셋을 가른다 — 타이틀 → 판 고르기 → 한 판.
///
/// `NavigationStack`을 안 쓰는 이유: 뒤로 가기가 스택이 아니다. 타이틀은 한 번 지나가면 다시
/// 안 오고, 판에서 나가면 언제나 목록이다. 갈래가 셋뿐이라 상태 하나로 가르는 게 더 정직하다.
struct RootView: View {
    @State private var store = LevelStore()
    @State private var viewport = ViewportSettings()
    @State private var showsTitle = true

    var body: some View {
        ZStack {
            DioramaBackdrop()

            if showsTitle {
                TitleView { dismissTitle() }
                    .transition(.opacity)
            } else if let model = store.current {
                PuzzleView(
                    model: model,
                    viewport: viewport,
                    // 탈출 카드의 "다음 판". 목록을 거치지 않고 곧장 그다음 판을 연다 —
                    // `store.open`이 `current`를 갈아 끼우면 아래 `.id`가 바뀌면서
                    // 씬이 통째로 새로 지어진다.
                    next: store.next(after: model.level),
                    open: { store.open($0) },
                    close: { store.closeLevel() }
                )
                    // **판마다 씬을 새로 짓는다.** `RealityView`의 `make`는 한 번만 도는데,
                    // 판이 바뀌면 차 구성 자체가 달라져서 갱신으로는 못 따라간다.
                    // 이름을 id로 걸어 두면 다른 판으로 갈 때 씬이 통째로 다시 만들어진다.
                    .id(model.level.name)
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
            } else {
                LevelCarouselView(store: store)
                    .transition(.opacity)
            }
        }
        .frame(minWidth: 420, minHeight: 620)
        .animation(.smooth(duration: 0.28), value: store.current?.level.name)
    }

    /// 타이틀은 스스로 넘어가기도 하고 눌러서 넘어가기도 한다. 둘이 겹쳐도 한 번만 넘어가게 둔다.
    private func dismissTitle() {
        guard showsTitle else { return }
        withAnimation(.smooth(duration: 0.45)) { showsTitle = false }
    }
}

#Preview {
    RootView()
}
