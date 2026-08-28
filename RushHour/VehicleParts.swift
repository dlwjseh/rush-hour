import RealityKit
import RushHourCore

/// 여러 차종이 나눠 쓰는 부품. `VehicleShapes.swift`의 조형들이 이걸 조합해서 차를 만든다.
///
/// **여기 있는 것들의 공통점은 "어느 차에 붙어도 같은 규칙"이라는 것이다.** 한 차종에만
/// 붙는 것(소방차 사다리, 경찰차 보닛 판, 구급차 십자)은 그 차종 옆에 두는 게 맞다 —
/// 여기로 올리면 어느 차에 쓰이는지가 파일을 훑어야 알 수 있게 된다.
@MainActor
extension VehicleModel {

    // MARK: - 공통 치수

    /// 바닥에 닿는 높이. 차체는 이만큼 떠 있고 그 아래를 바퀴가 채운다.
    static let ride: Float = 0.003
    static let wheelRadius: Float = 0.0082

    // MARK: - 캐빈 (유리창 띠 + 지붕)

    /// 차체 위에 유리창 띠를 두르고 그 위에 지붕을 얹는다.
    ///
    /// **지붕을 유리보다 한참 작게 만드는 게 요점이다.** 카메라가 위에서 내려다보기 때문에
    /// 지붕 윗면이 화면에서 가장 큰 면이 된다 — 지붕이 크면 유리가 옆구리에 두른 갈색 테두리로만
    /// 보이고 차는 색칠한 상자가 된다. 지붕을 줄여야 위에서 봤을 때 창문이 사방으로 둘러 보인다.
    ///
    /// 유리는 차체보다 좁다. 실제 차도 유리 부분이 차체 폭 안으로 들어가 있다.
    ///
    /// `offsetZ`는 캐빈을 차 한가운데에서 옆으로 밀 때만 쓴다 — 지금은 포크레인 하나뿐이다
    /// (운전실이 왼쪽에 붙고 그 옆으로 붐이 뻗는다). 자동차는 전부 가운데(0)다.
    ///
    /// 지붕 윗면 높이를 돌려준다 — 경광등이 그 위에 올라앉아야 한다.
    @discardableResult
    static func addCabin(
        to root: Entity,
        baseY: Float,
        length: Float,
        width: Float,
        offsetX: Float,
        offsetZ: Float = 0,
        glassHeight: Float,
        roofHeight: Float,
        color: DioramaColor
    ) -> Float {
        let glass = ModelEntity(
            mesh: .generateBox(
                width: length,
                height: glassHeight,
                depth: width * 0.82,
                cornerRadius: 0.003
            ),
            materials: [Diorama.glass.glossyPlastic]
        )
        glass.position = [offsetX, baseY + glassHeight / 2, offsetZ]
        root.addChild(glass)

        // 지붕은 캐빈을 거의 덮는다. 유리는 가장자리에 얇은 테두리로만 남아야 한다 —
        // 지붕을 작게 하면 유리 윗면이 넓은 검은 고원이 되어 차 위에 판을 얹은 것처럼 보인다.
        // 모서리 반지름은 높이의 절반을 넘을 수 없어서 여기서 거의 반원이 된다 — 그게 노린 것이다.
        let roof = ModelEntity(
            mesh: .generateBox(
                width: length * 0.86,
                height: roofHeight,
                depth: width * 0.72,
                cornerRadius: roofHeight * 0.48
            ),
            materials: [color.mattePlastic]
        )
        roof.position = [offsetX, baseY + glassHeight + roofHeight / 2, offsetZ]
        root.addChild(roof)

        return baseY + glassHeight + roofHeight
    }

    // MARK: - 경광등

    /// 앞머리 지붕 위 경광등. 색 한 덩어리는 그냥 지붕에 얹은 혹으로 보인다 —
    /// 차 폭을 가로질러 좌·중앙·우 세 토막으로 나눠야 진짜 라이트바처럼 읽힌다.
    /// 가운데는 양옆을 가르는 얇은 경계선 정도라 좌우 두 덩이보다 훨씬 좁다.
    ///
    /// 소방차·경찰차는 실제 사이렌 배색(빨강+흰색+빨강, 빨강+흰색+파랑)을 그대로 쓴다 —
    /// 구급차만 초록·아이보리 조합을 쓴다(`colors` 기본값).
    static func addSiren(
        to root: Entity,
        atX x: Float,
        topY: Float,
        width: Float,
        colors: (left: DioramaColor, center: DioramaColor, right: DioramaColor) =
            (Diorama.leaf, Diorama.ivory.lightened(0.6), Diorama.leaf)
    ) {
        let sirenHeight: Float = 0.003
        let sirenThickness: Float = 0.005
        let barSpan = width * 0.6
        let centerDepth = barSpan * 0.16
        let sideDepth = (barSpan - centerDepth) / 2
        let segments: [(color: DioramaColor, depth: Float)] = [
            (colors.left, sideDepth),
            (colors.center, centerDepth),
            (colors.right, sideDepth)
        ]

        var edge = -barSpan / 2
        for (color, depth) in segments {
            let z = edge + depth / 2
            let segment = ModelEntity(
                mesh: .generateBox(
                    width: sirenThickness,
                    height: sirenHeight,
                    depth: depth * 0.92,
                    cornerRadius: 0.0012
                ),
                materials: [color.mattePlastic]
            )
            segment.position = [x, topY + sirenHeight / 2, z]
            root.addChild(segment)
            edge += depth
        }
    }

    // MARK: - 헤드라이트

    /// 앞 끝에 박힌 작은 흰 두 점. 이것만으로 앞뒤가 정해진다.
    /// 무대가 흰색이어도 헤드라이트는 차체(원색) 위에 박히므로 그대로 읽힌다.
    ///
    /// 앞면과 딱 맞추면 화면에서 1픽셀이라 안 보인다 — 살짝 튀어나오게 둬야 읽힌다.
    /// 칸 사이에 틈(`vehicleInset`)이 있어서 이만큼은 삐져나와도 옆 칸을 안 넘는다.
    ///
    /// **흰 차(경찰차)에서는 `onWhite`를 켜라.** 흰 몸통에 흰 램프를 박으면 통째로 사라진다.
    static func addHeadlights(
        to root: Entity,
        atX x: Float,
        y: Float,
        width: Float,
        onWhite: Bool = false
    ) {
        let color = onWhite ? Diorama.trimOnWhite : Diorama.paper
        for z in [-width * 0.29, width * 0.29] {
            let lamp = ModelEntity(
                mesh: .generateBox(width: 0.004, height: 0.006, depth: 0.009, cornerRadius: 0.002),
                materials: [color.glossyPlastic]
            )
            lamp.position = [x + 0.0005, y, z]
            root.addChild(lamp)
        }
    }

    // MARK: - 바퀴

    /// 타이어 + 밝은 휠캡. 통짜 검은 원기둥은 멀리서 점으로만 보인다.
    ///
    /// 휠캡은 기본이 흰색이라 **흰 차에서는 `capColor`를 어둡게 넘겨야 한다.**
    static func addWheels(
        to root: Entity,
        atX positions: [Float],
        width: Float,
        capColor: DioramaColor = Diorama.paper.darkened(0.12)
    ) {
        let tire = Diorama.ink.mattePlastic
        let cap = capColor.mattePlastic

        for x in positions {
            for side in [Float(-1), 1] {
                let hub = Entity()
                // 실린더는 기본이 세로라 눕혀야 바퀴가 된다. 차 길이가 x축이니 축은 z축으로 눕힌다.
                hub.orientation = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
                hub.position = [x, wheelRadius, side * (width / 2 - 0.001)]

                let rubber = ModelEntity(
                    mesh: .generateCylinder(height: 0.005, radius: wheelRadius),
                    materials: [tire]
                )
                hub.addChild(rubber)

                let wheelCap = ModelEntity(
                    mesh: .generateCylinder(height: 0.007, radius: wheelRadius * 0.45),
                    materials: [cap]
                )
                hub.addChild(wheelCap)

                root.addChild(hub)
            }
        }
    }
}
