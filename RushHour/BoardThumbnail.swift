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

        // **길이를 항상 가로로 두고 그린 다음 세로 차만 통째로 돌린다.** 3D의 `VehicleModel`이
        // 차체를 만들어 놓고 돌려 세우는 것과 같은 방식이다 — 방향마다 따로 그리면 두 벌이 된다.
        let long: Double = span - inset * 2
        let across: Double = cell - inset * 2

        return plan(vehicle, length: long, across: across, cell: cell)
            .frame(width: long, height: across)
            .rotationEffect(.degrees(horizontal ? 0 : 90))
            .frame(width: width, height: height)
            // 빛은 3D 씬과 같이 왼쪽 위에서 온다. **돌리기 뒤에 그림자를 건다** —
            // 앞에 걸면 세로 차의 그림자만 같이 돌아가서 엉뚱한 쪽으로 밀린다.
            .shadow(
                color: Diorama.shadow.swiftUI.opacity(0.26),
                radius: cell * 0.14,
                x: cell * 0.04,
                y: cell * 0.09
            )
            .offset(x: x, y: y)
    }

    /// 위에서 내려다본 차 한 대. 길이가 가로(+x가 앞), 폭이 세로다.
    @ViewBuilder
    private func plan(_ vehicle: Vehicle, length: Double, across: Double, cell: Double) -> some View {
        let radius: Double = cell * 0.28
        let color: DioramaColor = bodyColor(of: vehicle)
        // 단색으로 칠하면 스티커처럼 납작해진다. 위아래 그러데이션이 플라스틱을 만든다.
        let paint = LinearGradient(
            colors: [color.lightened(0.16).swiftUI, color.darkened(0.05).swiftUI],
            startPoint: .top,
            endPoint: .bottom
        )

        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(paint)

            switch vehicle.kind {
            case .fire:      ladder(length: length, across: across)
            case .police:    hoodAndTrunk(length: length, across: across, radius: radius)
            case .ambulance: crossOnRoof(length: length, across: across, radius: radius)
            case .regular:   EmptyView()
            }

            if let x = beaconX(for: vehicle.kind, length: length) {
                beacon(atX: x, length: length, across: across)
            }
        }
    }

    /// 썸네일에서 쓰는 몸통 색. 3D의 `VehicleModel.color(of:)`와 짝이지만 **구급차만 다르다** —
    /// 3D에서는 흰 몸통 아래에 띠가 깔리는데, 여기서는 띠를 바탕으로 깔고 흰 지붕을 그 위에 얹는다.
    private func bodyColor(of vehicle: Vehicle) -> DioramaColor {
        if vehicle.isTarget { return Diorama.tomato }

        switch vehicle.kind {
        case .fire:      return Diorama.cherry
        case .police:    return Diorama.paper
        case .ambulance: return Diorama.tomato
        case .regular:   return Diorama.bodyColor(forVehicleID: vehicle.id)
        }
    }

    // MARK: - 긴급차 표식

    /// 소방차의 사다리. **이게 소방차를 목표차와 갈라 주는 전부다** — 카드에서는 판이 손톱만 해서
    /// 빨강 둘을 색으로는 못 가른다. 흰 격자가 있느냐 없느냐만 남는다.
    private func ladder(length: Double, across: Double) -> some View {
        let rail: Double = across * 0.11
        let reach: Double = across * 0.26
        let bars: Double = length * 0.62
        let shift: Double = -length * 0.15
        let rungs: Int = 5

        return ZStack {
            ForEach([-1.0, 1.0], id: \.self) { side in
                Capsule(style: .continuous)
                    .fill(Diorama.paper.swiftUI)
                    .frame(width: bars, height: rail)
                    .offset(x: shift, y: side * reach)
            }
            ForEach(0..<rungs, id: \.self) { index in
                let step: Double = bars / Double(rungs)
                let offset: Double = (Double(index) + 0.5) * step - bars / 2
                RoundedRectangle(cornerRadius: rail * 0.4, style: .continuous)
                    .fill(Diorama.paper.swiftUI)
                    .frame(width: rail * 0.9, height: reach * 2)
                    .offset(x: shift + offset, y: 0)
            }
        }
    }

    /// 경찰차의 보닛과 트렁크. 캐빈 앞뒤를 덮어 다섯 켜로 갈라 놓는다.
    /// 3D와 같이 검정이 아니라 파랑이다 — 이유는 `Diorama.patrol`에 적어 뒀다.
    private func hoodAndTrunk(length: Double, across: Double, radius: Double) -> some View {
        let hood: Double = length * 0.37
        let trunk: Double = length * 0.175

        return ZStack {
            Rectangle()
                .fill(Diorama.patrol.swiftUI)
                .frame(width: hood, height: across)
                .offset(x: length / 2 - hood / 2)
            Rectangle()
                .fill(Diorama.patrol.swiftUI)
                .frame(width: trunk, height: across)
                .offset(x: -length / 2 + trunk / 2)
        }
        // **크기를 차체에 맞춰 못 박고 나서 자른다.** 안 박으면 ZStack이 제일 큰 자식(보닛)
        // 크기로 줄어들고, 자르는 틀도 같이 줄어서 앞뒤 판이 통째로 잘려 나간다.
        .frame(width: length, height: across)
        // 몸통 모서리를 넘지 않게 잘라 낸다. 안 자르면 둥근 앞뒤에 각진 판이 튀어나온다.
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    /// 구급차의 흰 지붕과 빨간 십자. 바탕(`tomato`)이 지붕 둘레에 띠로 남는다.
    private func crossOnRoof(length: Double, across: Double, radius: Double) -> some View {
        let arm: Double = across * 0.56
        let thickness: Double = across * 0.20
        let shift: Double = -length * 0.08

        return ZStack {
            RoundedRectangle(cornerRadius: radius * 0.8, style: .continuous)
                .fill(Diorama.paper.swiftUI)
                .frame(width: length * 0.90, height: across * 0.74)

            RoundedRectangle(cornerRadius: thickness * 0.25, style: .continuous)
                .fill(Diorama.tomato.swiftUI)
                .frame(width: arm, height: thickness)
                .offset(x: shift)
            RoundedRectangle(cornerRadius: thickness * 0.25, style: .continuous)
                .fill(Diorama.tomato.swiftUI)
                .frame(width: thickness, height: arm)
                .offset(x: shift)
        }
    }

    /// 경광등 — 3D와 같이 셋이 공유하는 부품이다. 폭 방향으로 빨강·파랑이 나란히 선다.
    private func beacon(atX x: Double, length: Double, across: Double) -> some View {
        let bar: Double = max(1.5, length * 0.085)
        let half: Double = across * 0.26

        return VStack(spacing: 0) {
            Rectangle().fill(Diorama.beaconRed.swiftUI)
            Rectangle().fill(Diorama.beaconBlue.swiftUI)
        }
        .frame(width: bar, height: half * 2)
        .clipShape(RoundedRectangle(cornerRadius: bar * 0.35, style: .continuous))
        .offset(x: x)
    }

    /// 경광등이 앉는 자리. 3D에서 얹히는 지붕 위치를 그대로 따라간다 —
    /// 소방차는 앞쪽 운전석, 구급차는 지붕 앞머리, 경찰차는 캐빈 한가운데다.
    private func beaconX(for kind: VehicleKind, length: Double) -> Double? {
        switch kind {
        case .regular:   nil
        case .fire:      length * 0.36
        case .police:    -length * 0.10
        case .ambulance: length * 0.14
        }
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
