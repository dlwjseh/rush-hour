import SwiftUI
import RushHourCore

/// 화면 두 장(목록·판)이 같이 쓰는 조각들. 3D 씬과 같은 무광 플라스틱 느낌으로 맞춘다.

/// 왼쪽 위에서 빛이 들어오는 무대 조명을 배경에도 그대로 흉내낸다.
///
/// **평평한 흰색으로 두지 않는다.** 배경까지 순백이면 흰 카드가 어디서 시작하는지 안 보인다 —
/// 빛이 닿는 왼쪽 위를 희게, 가장자리를 받침색 쪽으로 눌러서 화면 자체에 얕은 굴곡을 준다.
struct DioramaBackdrop: View {
    var body: some View {
        ZStack {
            Diorama.canvas.swiftUI
            RadialGradient(
                colors: [Diorama.paper.swiftUI, .clear],
                center: UnitPoint(x: 0.22, y: 0.14),
                startRadius: 0,
                endRadius: 540
            )
            RadialGradient(
                colors: [.clear, Diorama.frame.swiftUI.opacity(0.6)],
                center: .center,
                startRadius: 200,
                endRadius: 660
            )
        }
        .ignoresSafeArea()
    }
}

/// 받침(plinth)에서 떠 있는 흰 조각 같은 버튼. 배경이 살짝 회색이라 순백이 알약으로 읽힌다.
struct PlinthButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .bold, design: .rounded))
            // **꺼진 버튼은 글자만 흐리고 알약은 그대로 둔다.** 알약째 흐리면 흰 알약이
            // 흰 배경에 녹아 없어져서 "못 누르는 버튼"이 아니라 "사라진 버튼"이 된다.
            // 크림 배경 때는 통하던 방식인데 화이트로 오면서 안 통하게 됐다.
            .foregroundStyle(Diorama.ink.swiftUI.opacity(isEnabled ? 1 : 0.28))
            .padding(.horizontal, 18)
            .padding(.vertical, 11)
            .background {
                Capsule(style: .continuous)
                    .fill(Diorama.paper.swiftUI)
                    // 대신 그림자를 뺀다 — 못 누르는 버튼은 떠 있지 않다.
                    .shadow(
                        color: Diorama.shadow.swiftUI.opacity(isEnabled ? (configuration.isPressed ? 0.10 : 0.18) : 0),
                        radius: configuration.isPressed ? 3 : 7,
                        y: configuration.isPressed ? 1 : 4
                    )
            }
            // **머리카락 테두리가 흰 버튼의 몸이다.** 이 버튼은 회색 배경 위에도 오고
            // 흰 카드 위(설정 화면)에도 오는데, 카드 위에서는 흰 알약이 바탕과 같은 색이라
            // 그림자 하나로 버틴다 — 꺼져서 그림자가 빠지는 순간 통째로 사라진다.
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(Diorama.frame.swiftUI, lineWidth: 1)
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.smooth(duration: 0.12), value: configuration.isPressed)
    }
}

/// 잉크로 채운 알약. **한 화면에 하나만 둔다** — 그 화면에서 할 일이 하나라고 말하는 버튼이다.
///
/// 흰 알약(`PlinthButtonStyle`)이 되돌리기·리셋처럼 곁가지 행동의 몸이라면, 이건 색을 뒤집어
/// 그것들과 갈라선다. 무채색 계조에서 제일 어두운 `ink`라 흰 배경 위에서도, 흰 카드 위에서도
/// 물러나지 않는다 — 판 그림을 본 눈이 다음으로 여기 걸린다.
///
/// 카드 폭이나 화면 폭에 맞추지 않고 **제 글자만큼만 넓다.** 카드 폭은 화면 크기에 따라
/// 잘리므로(`LevelCarouselView.carousel`) 거기 맞추려 들면 어떤 화면에서는 카드보다 넓어진다.
struct InkButtonStyle: ButtonStyle {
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

/// 등급 하나에 색 하나. **수는 안 보여준다** — 이 게임이 재는 건 수가 아니라 "풀었나"다.
extension Solver.Difficulty {
    /// 초록 → 주황 → 파랑 → 빨강. 정식 카드가 등급을 가르는 차례를 그대로 따랐다.
    ///
    /// **네 색은 색상이 서로 멀어야 한다.** 이 색은 카드 아래 띠 한 줄과 알약 하나에만
    /// 얹히므로 크기가 작다 — 작을수록 명도 차는 안 보이고 색상 차만 남는다.
    /// (보통이 예전에 `teal`이었을 때 입문 `leaf`와 구분되지 않았던 게 이 때문이다.)
    ///
    /// **흰 글자를 얹을 수 있을 만큼 진해야 한다.** 등급 이름은 언제나 이 색 위에
    /// 흰 글자로 올라간다. 원색 그대로 두면 특히 `tangerine`에서 안 읽혀서 눌렀고,
    /// 누른 양이 등급마다 다른 건 원색 밝기가 달라서다 — `blue`는 원래 어두워 그대로 쓴다.
    /// **대신 색상은 남겨야 한다** — 초록은 초록, 주황은 주황으로 읽혀야 무리가 나뉘어 보인다.
    var tint: DioramaColor {
        switch self {
        case .beginner:     Diorama.leaf.darkened(0.22)
        case .intermediate: Diorama.tangerine.darkened(0.16)
        case .advanced:     Diorama.blue
        case .expert:       Diorama.cherry.darkened(0.08)
        }
    }
}

/// 등급 표시. **얹히는 바닥이 둘이라 모양도 둘이다.**
///
/// 흰 바탕(판 화면 머리말)에서는 색 알약이라야 눈에 걸리고, 이미 등급 색이 깔린 바닥
/// (판 고르기 카드 아래 띠)에서는 알약이 군더더기다 — 바탕이 이미 그 색인데 색을 한 번 더
/// 칠할 이유가 없다. 거기서는 글자만 희게 얹는다.
struct DifficultyTag: View {
    let difficulty: Solver.Difficulty
    /// 이미 등급 색이 깔린 바닥 위인지. 그러면 알약을 벗고 흰 글자만 남는다.
    var onTint: Bool = false

    var body: some View {
        Text(difficulty.label)
            // 띠 위에서도 알약을 두르면서부터는 알약 자체가 무게를 지니므로 글자는 그렇게
            // 크지 않아도 된다.
            .font(.system(size: onTint ? 12 : 11, weight: .bold, design: .rounded))
            // 띠 위에서는 자간도 더 벌린다. 두 글자짜리 이름이 혼자 놓이므로
            // 붙여 쓰면 얼룩처럼 보이고, 벌려야 새겨 넣은 이름표로 읽힌다.
            .kerning(onTint ? 3 : 0.5)
            .foregroundStyle(Diorama.paper.swiftUI)
            .padding(.horizontal, onTint ? 12 : 10)
            .padding(.vertical, onTint ? 6 : 4)
            .background {
                if onTint {
                    // 바탕이 이미 등급 색이라 같은 색을 다시 칠하지 않는다 — 옅게 비치는
                    // 흰 알약으로 "이 글자는 곁가지가 아니라 표시다"만 얹는다.
                    Capsule(style: .continuous)
                        .fill(Diorama.paper.swiftUI.opacity(0.2))
                } else {
                    Capsule(style: .continuous)
                        .fill(difficulty.tint.swiftUI)
                }
            }
    }
}
