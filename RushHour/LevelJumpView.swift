import SwiftUI
import RushHourCore

/// 판 번호를 눌러 그 판으로 바로 이동하는 시트.
///
/// 카드를 한 장씩 넘기는 방식은 판이 늘어날수록 원하는 데까지 가는 게 일이 된다 —
/// 번호를 격자로 한눈에 펼쳐 두면 짚기만 하면 된다. `LevelCarouselView`의 pager가
/// 보여주는 "N / 전체" 자리를 누르면 여기로 온다.
struct LevelJumpView: View {
    let store: LevelStore
    let current: Level
    let jump: (Level) -> Void
    let close: () -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 5)

    var body: some View {
        ZStack {
            DioramaBackdrop()

            VStack(spacing: 0) {
                header
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(store.levels, id: \.id) { level in
                            cell(level)
                        }
                    }
                    .padding(.bottom, 24)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
        }
        .frame(minWidth: 360, minHeight: 440)
    }

    private var header: some View {
        ZStack {
            Text("판 고르기")
                .font(.system(size: 20, weight: .black, design: .rounded))
                .foregroundStyle(Diorama.ink.swiftUI)

            HStack {
                Spacer()
                Button {
                    close()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Diorama.ink.swiftUI)
                        .frame(width: 32, height: 32)
                        .background {
                            Circle().fill(Diorama.paper.swiftUI)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("닫기")
            }
        }
        .padding(.bottom, 20)
    }

    /// 지금 보고 있는 판은 잉크로 채워 두드러지고, 나머지는 흰 바탕에 번호만 있다 —
    /// 카드 띠와 같은 원칙으로 등급 색은 밑에 짧은 줄 하나에만 쓴다(칸 전체를 칠하면
    /// 번호가 부속처럼 보인다). 깬 판은 등급 색 도장을 모서리에 얹는다.
    private func cell(_ level: Level) -> some View {
        let isCurrent = level.id == current.id
        let cleared = store.isCleared(level)

        return Button {
            jump(level)
        } label: {
            VStack(spacing: 6) {
                Text(level.name)
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(isCurrent ? Diorama.paper.swiftUI : Diorama.ink.swiftUI)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                Capsule(style: .continuous)
                    .fill(isCurrent ? Diorama.paper.swiftUI.opacity(0.5) : level.difficulty.tint.swiftUI)
                    .frame(width: 16, height: 3)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isCurrent ? Diorama.ink.swiftUI : Diorama.paper.swiftUI)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Diorama.frame.swiftUI, lineWidth: isCurrent ? 0 : 1)
            }
            .overlay(alignment: .topTrailing) {
                if cleared {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(isCurrent ? Diorama.paper.swiftUI : level.difficulty.tint.swiftUI)
                        .padding(5)
                }
            }
        }
        .buttonStyle(JumpCellPressStyle())
    }
}

private struct JumpCellPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.smooth(duration: 0.12), value: configuration.isPressed)
    }
}

#Preview {
    LevelJumpView(store: LevelStore(), current: LevelCatalog.all[0], jump: { _ in }, close: {})
}
