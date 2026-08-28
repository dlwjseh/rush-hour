import SwiftUI
import RushHourCore

/// 설정. 지금 담긴 건 진행 초기화와 앱 정보 둘뿐이다 —
/// 소리(9단계)와 접근성(11단계)이 붙으면 여기로 들어온다.
struct SettingsView: View {
    let store: LevelStore
    let close: () -> Void

    /// 되돌릴 수 없는 일이라 한 번 더 묻는다.
    @State private var confirmingReset = false

    var body: some View {
        ZStack {
            DioramaBackdrop()

            VStack(spacing: 0) {
                header
                ScrollView {
                    VStack(spacing: 16) {
                        progressCard
                        aboutCard
                    }
                    .padding(.bottom, 24)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
        }
        .frame(minWidth: 360, minHeight: 440)
        .confirmationDialog("진행을 지울까?", isPresented: $confirmingReset, titleVisibility: .visible) {
            Button("전부 지운다", role: .destructive) { store.resetProgress() }
            Button("그만두기", role: .cancel) {}
        } message: {
            // **잠근다고 쓰지 마라 — 이 게임은 판을 잠그지 않는다.** 지워지는 건 깬 표시뿐이고
            // 판은 그대로 다 열려 있다. 지우고 나서 뭐가 달라지는지를 그대로 적는다.
            Text("깬 표시가 모두 지워진다. 되돌릴 수 없다.")
        }
    }

    private var header: some View {
        ZStack {
            Text("설정")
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

    // MARK: - 진행

    private var progressCard: some View {
        card(title: "진행") {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(store.cleared.count)")
                        .font(.system(size: 34, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Diorama.leaf.darkened(0.2).swiftUI)
                    Text("/ \(store.levels.count)판")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Diorama.ink.swiftUI.opacity(0.5))
                }

                Button("진행 초기화") { confirmingReset = true }
                    .buttonStyle(PlinthButtonStyle())
                    .disabled(store.cleared.isEmpty)
            }
        }
    }

    // MARK: - 앱 정보

    private var aboutCard: some View {
        card(title: "앱 정보") {
            VStack(alignment: .leading, spacing: 8) {
                info("이름", "RUSH HOUR")
                info("버전", Self.version)
                Text("러시아워는 ThinkFun의 보드게임이다. 이 앱은 그 규칙으로 만든 3D 퍼즐이다.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Diorama.ink.swiftUI.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
            }
        }
    }

    private func info(_ key: String, _ value: String) -> some View {
        HStack {
            Text(key)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(Diorama.ink.swiftUI.opacity(0.5))
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(Diorama.ink.swiftUI)
        }
    }

    private static var version: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        return short ?? "1.0"
    }

    // MARK: - 껍데기

    private func card<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 11, weight: .black, design: .rounded))
                .kerning(1.2)
                .foregroundStyle(Diorama.ink.swiftUI.opacity(0.4))

            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Diorama.paper.swiftUI)
                .shadow(color: Diorama.shadow.swiftUI.opacity(0.16), radius: 10, y: 5)
        }
    }
}

#Preview {
    SettingsView(store: LevelStore(), close: {})
}
