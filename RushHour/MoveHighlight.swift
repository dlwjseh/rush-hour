import RealityKit
import RushHourCore

/// 집은 차가 갈 수 있는 칸을 바닥에 밝혀 준다.
///
/// **여기에는 판정이 없다.** 갈 수 있는 범위는 `Board.movementRange`가 정하고 이건 그걸 칠하기만 한다 —
/// 화면이 규칙을 따로 계산하기 시작하면 둘이 조용히 어긋난다.
///
/// 칸 색은 **집은 차의 색**이다. 화면에 여러 차가 있어도 어느 차의 길인지 색으로 이어진다.
@MainActor
enum MoveHighlight {

    /// 타일 윗면에서 띄우는 높이. 그림자 얼룩(+0.0004)보다 위에 온다.
    private static let hover: Float = 0.0009

    /// 칸보다 한 겹 작다. 타일 경계에 딱 맞추면 격자선을 덮어 보드가 뭉개진다.
    private static let plateSize = BoardGeometry.cellSize - 0.011

    /// `container`의 내용을 이 차가 오갈 수 있는 칸으로 갈아 끼운다.
    ///
    /// **지금 덮고 있는 칸까지 포함한다.** 빈 칸만 칠하면 차가 서 있는 자리에 구멍이 뚫려
    /// 띠가 두 토막으로 끊겨 보인다 — 차를 집으면 떠오르니 그 아래도 그대로 드러난다.
    /// 앞으로 갈 칸은 머리에서, 뒤로 갈 칸은 꼬리에서 센다.
    static func show(
        for vehicle: Vehicle,
        range: ClosedRange<Int>,
        color: DioramaColor,
        in container: Entity
    ) {
        container.children.removeAll()

        for cell in vehicle.cells {
            container.addChild(plate(at: cell, color: color))
        }
        for steps in range where steps != 0 {
            let edge = steps > 0 ? vehicle.head : vehicle.tail
            let cell = edge.advanced(by: steps, along: vehicle.orientation)
            container.addChild(plate(at: cell, color: color))
        }
    }

    static func clear(_ container: Entity) {
        container.children.removeAll()
    }

    // MARK: - 판 하나

    private static let mesh = MeshResource.generatePlane(
        width: plateSize,
        depth: plateSize,
        cornerRadius: 0.004
    )

    private static func plate(at cell: Cell, color: DioramaColor) -> Entity {
        // **차와 같은 무광 플라스틱이다. Unlit으로 두지 마라.**
        // 빛을 안 받는 판을 깔면 같은 색인데도 차보다 어둡게 나온다 — 흰 바닥에서는
        // 바닥이 비쳐 올려 줘서 티가 안 났지만 검은 바닥에서는 길이 때 탄 얼룩으로 죽는다.
        // 픽셀로 재보면 칸이 #CEA3AD인데 같은 차의 지붕은 #FFDAE6이었다.
        // 색을 미리 밝혀 봐야 채도만 빠지고 밝기는 안 따라온다(#D2B1B9까지가 한계였다).
        // 같은 빛을 받게 두는 게 답이다 — 그러면 차 색과 저절로 같은 색이 된다.
        var material = color.mattePlastic
        // 검은 바닥이라 조금만 비쳐도 색이 통째로 빠진다. 거의 불투명하게 두되
        // 완전히 막지는 않는다 — 칸 사이 홈이 살짝 비쳐야 바닥에 깔린 것으로 보인다.
        material.blending = .transparent(opacity: 0.95)
        // 반투명이라 **깊이를 쓰면 안 된다.** 그림자 얼룩과 겹치는 순간 먼저 그려진 쪽이
        // 나중 쪽을 사각형 경계로 잘라내고, 시점을 돌리면 잘리는 쪽이 바뀐다.
        // `ShadowDecal`에 적어둔 그 함정이다.
        material.writesDepth = false

        let plate = ModelEntity(mesh: mesh, materials: [material])
        var position = BoardGeometry.center(of: cell)
        position.y = BoardGeometry.surfaceY + hover
        plate.position = position
        return plate
    }
}
