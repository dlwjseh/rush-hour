import SwiftUI
import RushHourCore

/// 판 하나를 끝까지 플레이하는 화면 — 밀고, 물리고, 다시 하고, 탈출한다.
///
/// **수를 세지 않는다.** 몇 수에 풀었는지는 화면 어디에도 안 나오고, 최단 수도 안 보여준다.
/// 그래서 되돌리기는 비용이 없고 마음껏 더듬어 볼 수 있다 — 이 게임이 재는 건 수가 아니라 "풀었나"다.
struct PuzzleView: View {
    let model: PuzzleModel
    let viewport: ViewportSettings
    /// 순서상 바로 다음 판. 마지막 판이면 nil이고, 그때는 탈출 카드에 "다음 판"이 안 뜬다.
    let next: Level?
    /// 다음 판을 연다. 목록을 거치지 않고 곧장 넘어간다.
    let open: (Level) -> Void
    /// 목록으로 돌아간다. 판을 깬 뒤에도, 도중에 그만둘 때도 여기로 나간다.
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            BoardScene(model: model, viewport: viewport)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay { clearedCard }
            controls
            hint
        }
        .padding(24)
        .animation(.smooth(duration: 0.3), value: model.phase)
    }

    // MARK: - 머리말

    /// 나가는 길은 왼쪽 위, 화면고정은 오른쪽 위. 판 이름이 가운데 오도록 양쪽에 같은 폭을
    /// 두는 게 원칙이지만, 이 HStack 자체가 이미 헤더 전체 폭을 차지하고(`Spacer` 둘이 밀어낸다)
    /// 그 위에 제목 `VStack`이 독립된 층으로 가운데 놓이므로 좌우 폭이 달라도 제목은 그대로 가운데다.
    private var header: some View {
        ZStack {
            VStack(spacing: 5) {
                Text(model.level.name)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .kerning(0.5)
                    .foregroundStyle(Diorama.ink.swiftUI)

                DifficultyTag(difficulty: model.level.difficulty)
            }

            HStack {
                Button {
                    close()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Diorama.ink.swiftUI)
                        .frame(width: 34, height: 34)
                        .background {
                            Circle()
                                .fill(Diorama.paper.swiftUI)
                                .shadow(color: Diorama.shadow.swiftUI.opacity(0.18), radius: 6, y: 3)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("목록으로")

                Spacer()

                lockToggle
            }
        }
    }

    /// 화면고정 체크. 켜면 `BoardScene`의 궤도 회전이 멈춘다 — 판이 바뀌어도, 앱을 다시 켜도
    /// 이 값은 그대로다(`ViewportSettings`가 전역으로 저장한다).
    private var lockToggle: some View {
        Button {
            viewport.locked.toggle()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: viewport.locked ? "checkmark.square.fill" : "square")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Diorama.ink.swiftUI.opacity(viewport.locked ? 1 : 0.35))
                Text("화면고정")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Diorama.ink.swiftUI.opacity(0.6))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("화면고정")
        .accessibilityValue(viewport.locked ? "켬" : "끔")
    }

    // MARK: - 조작

    /// 되돌리기와 리셋. 다시실행은 없다 — 물린 수를 굳이 되살리는 일이 퍼즐에서는 거의 없다.
    private var controls: some View {
        HStack(spacing: 14) {
            Button {
                model.undo()
            } label: {
                Label("되돌리기", systemImage: "arrow.uturn.backward")
            }
            .disabled(!model.canUndo)

            Button {
                model.reset()
            } label: {
                Label("리셋", systemImage: "arrow.counterclockwise")
            }
            .disabled(!model.canReset)
        }
        .buttonStyle(PlinthButtonStyle())
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    /// 드래그 하나가 두 가지 일을 해서, 무엇이 갈리는지는 말해 줘야 한다.
    private var hint: some View {
        Label("차를 끌면 차가 · 빈 곳을 끌면 시점이", systemImage: "hand.draw")
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(Diorama.ink.swiftUI.opacity(0.45))
    }

    // MARK: - 탈출

    /// 목표차가 보드 밖으로 다 나간 **뒤에** 올라온다. 차가 나가는 걸 가리면 안 되기 때문에
    /// 국면이 `.cleared`로 넘어가는 시점을 `PuzzleModel`이 잡아 준다.
    ///
    /// **여기서 할 일은 "다음 판"이다.** 목록으로 나가면 카드를 다시 찾아 넘기고 시작을
    /// 눌러야 하는데, 방금 한 판을 깬 사람이 다음에 하려는 건 거의 언제나 그다음 판이다 —
    /// 그래서 잉크 알약(이 카드의 본 행동)이 다음 판을 맡고, 목록은 흰 알약으로 물러난다.
    /// 마지막 판을 깨면 다음이 없으니 목록만 남는다.
    @ViewBuilder
    private var clearedCard: some View {
        if model.phase == .cleared {
            VStack(spacing: 20) {
                Text("탈출!")
                    .font(.system(size: 42, weight: .black, design: .rounded))
                    .kerning(2)
                    .foregroundStyle(Diorama.tomato.swiftUI)

                VStack(spacing: 12) {
                    if let next {
                        Button("다음 판") { open(next) }
                            .buttonStyle(InkButtonStyle())
                    }

                    Button("목록으로") { close() }
                        .buttonStyle(PlinthButtonStyle())
                }
            }
            .padding(.horizontal, 48)
            .padding(.vertical, 34)
            .background {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Diorama.paper.swiftUI)
                    .shadow(color: Diorama.shadow.swiftUI.opacity(0.28), radius: 26, y: 12)
            }
            // 카드가 통째로 튀어 오르지 않게 살짝 작은 데서 커진다 — 무대 위로 밀어 올리는 느낌.
            .transition(.scale(scale: 0.88).combined(with: .opacity))
        }
    }
}

#Preview {
    ZStack {
        DioramaBackdrop()
        if let level = LevelCatalog.all.first {
            PuzzleView(
                model: PuzzleModel(level: level),
                viewport: ViewportSettings(),
                next: LevelCatalog.all.dropFirst().first,
                open: { _ in },
                close: {}
            )
        }
    }
}
