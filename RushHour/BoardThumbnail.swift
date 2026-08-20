import SwiftUI
import RushHourCore

/// 판 하나를 위에서 내려다본 작은 그림. 카드에서 "아, 그 판" 하고 알아보게 하는 게 하는 일이다.
///
/// 3D 씬과 같은 규칙을 따른다 — 나무 받침, 검은 바닥, 차 색은 `Diorama.bodyColor(forVehicleID:)`,
/// 그리고 **출구는 받침 테두리를 그 줄만큼 도려낸 자리다.** 3D에서 얹는 방식이 전부 실패했던
/// 것과 같은 이유로, 여기서도 화살표나 색칠한 활주로를 올리지 않는다.
///
/// 여기는 규칙을 모른다 — 받은 `Board`를 그리기만 한다.
struct BoardThumbnail: View {
    let board: Board

    /// 목표차를 오른쪽으로 몇 칸 밀어 둘지. 타이틀 화면에서 차가 빠져나가는 데 쓴다.
    var targetOffset: Double = 0

    /// 차를 감춘다. 아직 안 열린 판은 빈 받침만 보여준다 — 판을 미리 풀어 보게 두지 않으려는 것이다.
    var showsVehicles: Bool = true

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let rim = side * 0.052
            let cell = (side - rim * 2) / Double(Board.size)

            ZStack(alignment: .topLeading) {
                plinth(side: side, rim: rim, cell: cell)
                floor(rim: rim, cell: cell)
                grooves(rim: rim, cell: cell)

                if showsVehicles {
                    ForEach(board.vehicles) { vehicle in
                        car(vehicle, rim: rim, cell: cell)
                    }
                }
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - 받침

    /// 출구 줄에서 테두리가 끊긴다. 윤곽이 한 입 베어 물린 것처럼 보여야 뚫린 걸로 읽힌다.
    ///
    /// **받침이 이 그림에서 유일한 윤곽이다.** 카드가 흰색이라 나무 테두리가 판의 경계를
    /// 통째로 맡는다 — 여기가 옅어지면 도려낸 출구도 같이 안 보이게 된다.
    private func plinth(side: Double, rim: Double, cell: Double) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: side * 0.085, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Diorama.walnut.lightened(0.16).swiftUI, Diorama.walnut.swiftUI],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Rectangle()
                .frame(width: rim * 2, height: cell)
                .position(
                    x: side - rim * 0.5,
                    y: rim + cell * (Double(board.exitRow) + 0.5)
                )
                .blendMode(.destinationOut)
        }
        // 도려내기가 받침 안에서만 일어나게 묶는다. 안 묶으면 뒤에 깔린 배경까지 뚫는다.
        .compositingGroup()
        .frame(width: side, height: side)
    }

    /// 검은 바닥. **여기서만 `asphalt`를 조금 들어 올린다** — 3D에서는 조명이 알아서
    /// 들어 올려 주지만 2D에는 빛이 없어서, 적힌 값 그대로 칠하면 흰 카드에 뚫린
    /// 구멍처럼 보인다.
    private func floor(rim: Double, cell: Double) -> some View {
        RoundedRectangle(cornerRadius: cell * 0.16, style: .continuous)
            .fill(Diorama.asphalt.lightened(0.1).swiftUI)
            .frame(width: cell * 6, height: cell * 6)
            .offset(x: rim, y: rim)
    }

    /// 주차 칸 홈. 3D에서 타일 사이에 파인 **검은 홈**을 옮긴 것이라 여기서도 검게 긋는다 —
    /// 나무색으로 그으면 판에서 제일 센 것이 격자가 되어 차보다 먼저 눈에 든다.
    /// 바닥을 밝혀 칠해 뒀기 때문에(`floor`) 검은 선이 그 위에서 얕게 갈라 준다.
    private func grooves(rim: Double, cell: Double) -> some View {
        Path { path in
            for line in 1..<Board.size {
                let d = cell * Double(line)
                path.move(to: CGPoint(x: d, y: 0))
                path.addLine(to: CGPoint(x: d, y: cell * 6))
                path.move(to: CGPoint(x: 0, y: d))
                path.addLine(to: CGPoint(x: cell * 6, y: d))
            }
        }
        .stroke(Diorama.asphalt.darkened(0.45).swiftUI, lineWidth: max(0.5, cell * 0.045))
        .frame(width: cell * 6, height: cell * 6, alignment: .topLeading)
        .offset(x: rim, y: rim)
    }

    // MARK: - 차

    private func car(_ vehicle: Vehicle, rim: Double, cell: Double) -> some View {
        let horizontal: Bool = vehicle.orientation == .horizontal
        let inset: Double = cell * 0.11
        let span: Double = cell * Double(vehicle.length)
        let width: Double = (horizontal ? span : cell) - inset * 2
        let height: Double = (horizontal ? cell : span) - inset * 2
        let shift: Double = vehicle.isTarget ? targetOffset : 0
        let x: Double = rim + cell * (Double(vehicle.col) + shift) + inset
        let y: Double = rim + cell * Double(vehicle.row) + inset

        let color: DioramaColor = vehicle.isTarget
            ? Diorama.tomato
            : Diorama.bodyColor(forVehicleID: vehicle.id)
        // 위에서 내려다본 무광 플라스틱. 단색으로 칠하면 스티커처럼 납작해진다.
        let paint = LinearGradient(
            colors: [color.lightened(0.16).swiftUI, color.darkened(0.05).swiftUI],
            startPoint: .top,
            endPoint: .bottom
        )

        return RoundedRectangle(cornerRadius: cell * 0.28, style: .continuous)
            .fill(paint)
            .frame(width: width, height: height)
            // 빛은 3D 씬과 같이 왼쪽 위에서 온다.
            .shadow(
                color: Diorama.shadow.swiftUI.opacity(0.26),
                radius: cell * 0.14,
                x: cell * 0.04,
                y: cell * 0.09
            )
            .offset(x: x, y: y)
    }
}

#Preview {
    ZStack {
        DioramaBackdrop()
        HStack(spacing: 20) {
            BoardThumbnail(board: LevelCatalog.all[0].board)
            BoardThumbnail(board: LevelCatalog.all[11].board)
            BoardThumbnail(board: LevelCatalog.all[7].board, showsVehicles: false)
        }
        .padding(30)
    }
}
