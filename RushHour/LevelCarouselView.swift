import SwiftUI
import RushHourCore

/// 판 고르는 화면. 한 판씩 크게 보여주고 좌우로 넘긴다.
///
/// **판을 잠그지 않는다.** 열두 판 아무거나 언제든 열 수 있다 — 순서가 곧 난이도 순서라
/// 처음 하는 사람은 어차피 앞에서부터 한다. 진행 기록은 깬 표시와 머리말 숫자로만 나온다.
///
/// 카드를 한 장씩 넘기는 방식이라 **열 판쯤 지나면 원하는 데까지 가는 게 일이다.** 그래서
/// 들어올 때 지금 할 판으로 데려다 놓고, 아래에 좌우 버튼을 둔다(Mac은 손가락으로 못 쓸어 넘긴다).
struct LevelCarouselView: View {
    let store: LevelStore

    /// 지금 가운데 있는 판의 이름. `scrollPosition`이 읽고 쓴다.
    @State private var focused: String?
    @State private var showsSettings = false
    @State private var showsJumpSheet = false

    var body: some View {
        VStack(spacing: 0) {
            header
            if store.levels.isEmpty {
                emptyState
            } else {
                carousel
                pager
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 18)
        .sheet(isPresented: $showsSettings) {
            SettingsView(store: store) { showsSettings = false }
        }
        .sheet(isPresented: $showsJumpSheet) {
            LevelJumpView(store: store, current: store.levels[focusedIndex]) { level in
                jump(to: level)
            } close: {
                showsJumpSheet = false
            }
        }
        .task { focusCurrentLevel() }
    }

    // MARK: - 머리말

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("RUSH HOUR")
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .kerning(1.5)
                    .foregroundStyle(Diorama.ink.swiftUI)

                // 몇 수에 풀었는지는 안 세지만, 어디까지 왔는지는 보여준다.
                Text(store.allCleared ? "모두 탈출했다" : "\(store.levels.count)판 중 \(store.cleared.count)판")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Diorama.ink.swiftUI.opacity(0.45))
            }

            Spacer()

            Button {
                showsSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Diorama.ink.swiftUI)
                    .frame(width: 34, height: 34)
                    .background {
                        Circle()
                            .fill(Diorama.paper.swiftUI)
                            .shadow(color: Diorama.shadow.swiftUI.opacity(0.18), radius: 6, y: 3)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("설정")
        }
        .padding(.bottom, 14)
    }

    /// 판이 하나도 없을 때. `make-level` 스킬로 첫 판을 넣기 전까지만 보인다.
    private var emptyState: some View {
        Text("아직 만든 판이 없다")
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(Diorama.ink.swiftUI.opacity(0.45))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - 카드

    /// 카드 줄과 시작 버튼은 **한 덩어리다.** 버튼이 카드 바로 밑에 붙어 있어야 카드에 딸린
    /// 것으로 읽히므로, 남는 세로 공간이 둘 사이에 끼어들면 안 된다 — 그래서 둘을 같이 묶어
    /// 가운데 두고, 스크롤 뷰는 세로로만 내용에 맞춰 재운다(안 그러면 혼자 끝까지 늘어난다).
    private var carousel: some View {
        GeometryReader { geo in
            // 옆 카드가 조금 비어져 나와야 "더 있다"가 보인다.
            // 카드 높이는 판 그림(정사각형)이 정하므로 세로도 같이 봐야 넘치지 않는다 —
            // 빼는 값은 판 그림 밖에 붙는 것들(제목 줄·여백·등급 띠·그림자 자리·시작 버튼)의 높이다.
            let width = min(geo.size.width - 72, geo.size.height - 200, 420)
            let margin = max(0, (geo.size.width - width) / 2)

            VStack(spacing: 16) {
                ScrollView(.horizontal) {
                    HStack(spacing: 16) {
                        ForEach(store.levels, id: \.id) { level in
                            card(level: level)
                                .frame(width: width)
                                .id(level.id)
                        }
                    }
                    .scrollTargetLayout()
                    // 카드 그림자가 잘리지 않게 위아래로 자리를 준다. 스크롤 뷰가 내용 높이에
                    // 딱 맞춰 서기 때문에 이 여백이 없으면 그림자가 경계에서 뭉텅 잘린다.
                    .padding(.vertical, 14)
                }
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $focused)
                // `.hidden`이 아니라 `.never`다 — Mac에서 "스크롤 막대 항상 표시"로 두면
                // `.hidden`은 시스템이 도로 그려서 카드 밑에 검은 막대가 걸린다.
                .scrollIndicators(.never)
                .safeAreaPadding(.horizontal, margin)
                .fixedSize(horizontal: false, vertical: true)

                startButton
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// **흰 카드에 등급 색 띠 한 줄.** 정식 러시아워 카드가 그렇게 생겼다 —
    /// 카드는 판을 담는 흰 종이고, 색은 맨 위 띠에만 있다.
    ///
    /// 카드를 통째로 등급 색으로 칠해 본 적이 있는데, 그러면 카드 안에서 제일 큰 면이 색이라
    /// **판 그림이 그 위에 놓인 부속처럼 보인다.** 띠로 물러나면 카드에서 가장 센 것이 다시
    /// 판 그림이 되고, 등급은 넘길 때 위에서 색만 바뀌며 따라온다.
    ///
    /// 띠가 맨 위인 건 판 이름이 곧 번호라 카드 번호를 따로 안 적어도 되기 때문이다 — 이름
    /// 하나만 띠 색 위로 올려서 등급과 한 줄에 묶고, 흰 바탕은 판 그림 하나만 남긴다.
    private func card(level: Level) -> some View {
        let cleared = store.isCleared(level)

        return Button {
            store.open(level)
        } label: {
            VStack(spacing: 0) {
                cardBand(level: level, cleared: cleared)

                // 판 그림 위아래로 넉넉히 비운다. 카드에서 유일하게 눈이 머무는 곳이라
                // 사방이 트여 있어야 "액자에 걸린 판"으로 보인다 — 띠에 붙으면
                // 그림이 아니라 목록 한 줄처럼 읽힌다.
                BoardThumbnail(level: level)
                    .padding(.horizontal, 18)
                    .padding(.top, 24)
                    .padding(.bottom, 26)
            }
            .frame(maxWidth: .infinity)
            .background(Diorama.paper.swiftUI)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            // 흰 카드가 흰 배경 위에 놓인다. 그림자만으로는 빛이 닿는 왼쪽 위에서 윤곽이
            // 녹으므로, 머리카락 테두리가 카드의 몸이다 — 흰 알약과 같은 규칙이다.
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Diorama.frame.swiftUI, lineWidth: 1)
            }
            .shadow(color: Diorama.shadow.swiftUI.opacity(0.18), radius: 14, y: 7)
        }
        .buttonStyle(CardPressStyle())
    }

    /// 카드 맨 위 등급 띠. 왼쪽에 이름·깬 표시, 오른쪽에 등급 — 하나가 색 바탕이라
    /// 나머지는 전부 흰 글자다(`onTint`와 같은 규칙). 카드 폭을 꽉 채워야 "카드에 붙은
    /// 이름표"로 읽힌다 — 여백을 두면 그냥 색칠한 상자가 하나 더 놓인 것처럼 보인다.
    ///
    /// **띠는 카드에서 색을 맡은 유일한 면이라 두께가 곧 목소리 크기다.** 얇게 두면
    /// 흰 카드 위에 깔린 밑줄로 보이고, 이만큼 두꺼워야 카드를 넘길 때 색이 먼저 눈에 든다.
    private func cardBand(level: Level, cleared: Bool) -> some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                // 판 이름이 숫자 하나뿐이라 곁에 아무것도 없으면 왜 숫자만 덜렁 있는지
                // 안 읽힌다. "LEVEL."이 그 숫자가 뭘 세는 숫자인지 말해 준다.
                Text("LEVEL.")
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .foregroundStyle(Diorama.paper.swiftUI.opacity(0.65))

                Text(level.name)
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .foregroundStyle(Diorama.paper.swiftUI)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            if cleared {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Diorama.paper.swiftUI)
            }

            Spacer(minLength: 4)

            DifficultyTag(difficulty: level.difficulty, onTint: true)
        }
        .padding(.leading, 25)
        .padding(.trailing, 22)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(level.difficulty.tint.swiftUI)
    }

    // MARK: - 시작

    /// **카드 밖에 있다.** 카드는 "이 판이 어떻게 생겼나"를 보여주는 그림이고,
    /// 시작은 이 화면에 하나뿐인 행동이라 넘겨도 자리가 안 바뀌는 게 맞다 —
    /// 카드 안에 있을 때는 버튼이 판마다 하나씩 따라와서, 넘길 때마다 카드와 같이 흘러갔다.
    ///
    /// 카드 폭에 맞추지 않고 제 글자만큼만 넓다. 카드 폭은 화면 크기에 따라 잘리는데(`carousel`),
    /// 거기 맞추려 들면 어떤 화면에서는 카드보다 넓어져서 도로 어긋난다.
    private var startButton: some View {
        let level = store.levels[focusedIndex]
        return Button {
            store.open(level)
        } label: {
            // 회색 배경 위에서 유일하게 어두운 덩어리다. 흰 알약(`PlinthButtonStyle`)은
            // 되돌리기처럼 곁가지 행동의 몸이고, 이 화면의 본 행동은 색을 뒤집어 구분한다.
            Text(store.isCleared(level) ? "다시 하기" : "시작")
        }
        .buttonStyle(StartButtonStyle())
        // 카드가 바뀌면 글자도 바뀐다. 넘기는 동안 글자가 튀지 않게 같이 흐른다.
        .animation(.smooth(duration: 0.2), value: store.isCleared(level))
    }

    // MARK: - 넘기기

    /// 몇 번째 판인지와 좌우 버튼. 버튼은 Mac을 위한 것이다 — 마우스로는 쓸어 넘길 수 없다.
    private var pager: some View {
        HStack(spacing: 16) {
            stepButton(-1, icon: "chevron.left", label: "이전 판")

            // 좌우로 한 판씩 넘기는 것과 별개로, 이 숫자 자체가 "몇 판 중 몇 번째"를 이미
            // 말하고 있어 번호로 바로 뛰는 입구로 쓰기 좋다 — 판이 늘어날수록 한 장씩
            // 넘겨서 원하는 데까지 가는 게 일이 되므로.
            Button {
                showsJumpSheet = true
            } label: {
                Text("\(focusedIndex + 1) / \(store.levels.count)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Diorama.ink.swiftUI.opacity(0.55))
                    .frame(minWidth: 62)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("판 번호로 이동")

            stepButton(1, icon: "chevron.right", label: "다음 판")
        }
        .padding(.top, 14)
    }

    private func stepButton(_ delta: Int, icon: String, label: String) -> some View {
        let usable = store.levels.indices.contains(focusedIndex + delta)
        return Button {
            step(by: delta)
        } label: {
            Image(systemName: icon)
                // 끝에 닿으면 화살표만 흐린다. 흰 동그라미까지 흐리면 배경에 녹아 사라져서
                // 버튼이 있던 자리가 통째로 비어 보인다 — `PlinthButtonStyle`과 같은 규칙이다.
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Diorama.ink.swiftUI.opacity(usable ? 1 : 0.22))
                .frame(width: 32, height: 32)
                .background {
                    Circle().fill(Diorama.paper.swiftUI)
                }
        }
        .buttonStyle(.plain)
        .disabled(!usable)
        .keyboardShortcut(delta < 0 ? .leftArrow : .rightArrow, modifiers: [])
        .accessibilityLabel(label)
    }

    // MARK: - 지금 보는 판

    private var focusedIndex: Int {
        guard let focused, let index = store.levels.firstIndex(where: { $0.id == focused }) else {
            return 0
        }
        return index
    }

    private func step(by delta: Int) {
        let next = focusedIndex + delta
        guard store.levels.indices.contains(next) else { return }
        withAnimation(.smooth(duration: 0.3)) { focused = store.levels[next].id }
    }

    /// 판 고르기 시트에서 번호를 짚었을 때. 시트를 먼저 닫고 카드를 그 자리로 스크롤한다.
    private func jump(to level: Level) {
        showsJumpSheet = false
        withAnimation(.smooth(duration: 0.3)) { focused = level.id }
    }

    /// 들어올 때 지금 할 판을 가운데 둔다.
    ///
    /// **판을 깨고 돌아오면 방금 깬 그 판이 걸려야 한다** — `upNext`(다음에 할 안 깬 판)를 쓰면
    /// 방금 깬 판을 지나쳐 그다음 판으로 가 버린다. `lastOpened`가 방금 연 판을 기억하고 있으니
    /// 그게 있으면 그걸 쓰고, 앱을 막 켜서 아직 아무것도 안 열었을 때만 `upNext`로 돌아간다.
    /// 첫 배치라 애니메이션 없이 놓는다 — 열두 판을 훑고 지나가는 게 보이면 안 된다.
    private func focusCurrentLevel() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            focused = store.lastOpened?.id ?? store.upNext?.id ?? store.levels.last?.id
        }
    }
}

/// 카드 아래 시작 버튼. 잉크로 채운 알약이라 흰 배경에서도, 흰 카드 옆에서도 물러나지 않는다.
private struct StartButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundStyle(Diorama.paper.swiftUI)
            .padding(.horizontal, 52)
            .padding(.vertical, 14)
            .background {
                Capsule(style: .continuous)
                    .fill(Diorama.ink.swiftUI)
                    .shadow(
                        color: Diorama.shadow.swiftUI.opacity(configuration.isPressed ? 0.14 : 0.26),
                        radius: configuration.isPressed ? 4 : 10,
                        y: configuration.isPressed ? 2 : 5
                    )
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.smooth(duration: 0.12), value: configuration.isPressed)
    }
}

/// 카드가 눌리면 살짝 가라앉는다. 알약 버튼과 달리 카드는 크기 변화가 조금만 있어야 자연스럽다.
private struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.smooth(duration: 0.14), value: configuration.isPressed)
    }
}

#Preview {
    ZStack {
        DioramaBackdrop()
        LevelCarouselView(store: LevelStore())
    }
}
