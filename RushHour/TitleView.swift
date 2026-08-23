import SwiftUI
import RushHourCore

/// 앱을 켜면 잠깐 떴다가 스스로 목록으로 넘어가는 화면.
///
/// 버튼이 없으니 **기다리게 만들지 않는 게 전부다.** 그래서 1.6초 안에 끝나고, 아무 데나 누르면
/// 바로 넘어간다. 그 짧은 시간에 보여줄 게 하나뿐이라 이 게임의 한 문장 —
/// "혼잡한 도로를 탈출하자" — 를 그대로 연기한다.
///
/// 문구를 "빨간 차를 빼내라"에서 바꿨다 — 목표차 색은 판마다 다르게 지정할 수 있는데
/// (`LevelPalette.targetColors`), 여기 쓰는 맛보기 판(`LevelCatalog.all.first`)이 우연히
/// 빨강이라고 해서 게임 전체가 "빨간 차"를 찾는 것처럼 말하면 안 된다.
struct TitleView: View {
    let onFinish: () -> Void

    @State private var appeared = false
    @State private var escaped = false

    /// 목록으로 넘어가기까지. 짧게 잡되 차가 다 나가는 건 보이도록.
    private static let dwell: Duration = .seconds(1.6)

    var body: some View {
        VStack(spacing: 26) {
            wordmark
            board
            Text("혼잡한 도로를 탈출하자")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .kerning(1.5)
                .foregroundStyle(Diorama.ink.swiftUI.opacity(0.45))
                .opacity(appeared ? 1 : 0)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // 배경 어디를 눌러도 넘어간다 — 로고를 겨냥하게 만들 이유가 없다.
        .contentShape(Rectangle())
        .onTapGesture { onFinish() }
        .task { await run() }
    }

    /// 두 줄로 쌓고 아래 줄만 목표차 색으로 둔다. 화면에서 tomato는 언제나 "빼내야 하는 것"이다.
    private var wordmark: some View {
        VStack(spacing: -6) {
            Text("RUSH")
                .foregroundStyle(Diorama.ink.swiftUI)
            Text("HOUR")
                .foregroundStyle(Diorama.tomato.swiftUI)
        }
        .font(.system(size: 52, weight: .black, design: .rounded))
        .kerning(4)
        .shadow(color: Diorama.shadow.swiftUI.opacity(0.12), radius: 8, y: 4)
        .scaleEffect(appeared ? 1 : 0.92)
        .opacity(appeared ? 1 : 0)
    }

    /// 제일 쉬운 판을 쓴다. 차가 둘뿐이라 작게 줄여도 빨간 차가 나가는 게 그대로 읽힌다.
    /// 판이 하나도 없으면(`make-level` 스킬로 첫 판을 넣기 전) 그냥 비워 둔다.
    @ViewBuilder
    private var board: some View {
        if let level = LevelCatalog.all.first {
            BoardThumbnail(level: level, targetOffset: escaped ? 4.4 : 0)
                .frame(width: 180, height: 180)
                .opacity(appeared ? 1 : 0)
        }
    }

    private func run() async {
        withAnimation(.smooth(duration: 0.4)) { appeared = true }
        try? await Task.sleep(for: .seconds(0.5))
        // 나갈 때는 easeIn이다. easeOut으로 하면 떠나는 게 아니라 주차하는 것처럼 보인다.
        withAnimation(.easeIn(duration: 0.7)) { escaped = true }
        try? await Task.sleep(for: Self.dwell - .seconds(0.5))
        guard !Task.isCancelled else { return }
        onFinish()
    }
}

#Preview {
    ZStack {
        DioramaBackdrop()
        TitleView(onFinish: {})
    }
}
