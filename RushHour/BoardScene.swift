import SwiftUI
import RealityKit
import RushHourCore

/// 보드 한 판을 3D로 그리고, 손가락으로 차를 민다.
///
/// 카메라를 궤도로 돌린다. 보드는 고정하고 카메라만 움직이므로
/// 조명이 월드에 붙박여 있고, 각도를 바꾸면 빛과 그림자가 실제로 달라진다.
///
/// **드래그 두 갈래를 손가락 수로 나누지 않는다** — Mac에 두 손가락 드래그가 없다.
/// 차 위에서 시작하면 차가, 빈 곳에서 시작하면 시점이 움직인다.
struct BoardScene: View {
    let model: PuzzleModel
    /// 화면고정 체크와 마지막 각도. 판을 나갈 때 지금 각도를 여기 저장하고,
    /// 새로 들어올 때는 여기서 읽어 이어 본다 — 화면고정과는 별개의 값이다.
    let viewport: ViewportSettings

    /// 카메라의 수평 각도(라디안). 보드를 기준으로 몇 시 방향에서 보는지.
    /// **처음 값은 `viewport`가 정한다** — 저장된 각도가 있으면 그걸로, 없으면 기본값으로 켜진다.
    @State private var azimuth: Float
    /// 올려다본 높이 각도. 0이면 눈높이, π/2면 정수리.
    /// 조금 높게 잡아야 세로로 긴 화면에서 보드가 화면을 더 채운다.
    @State private var elevation: Float
    /// 드래그를 시작할 때의 각도. 손가락 이동량을 여기에 더한다.
    @State private var anchorAngles: SIMD2<Float>?

    /// 지금 손에 쥔 차. 없으면 아무것도 안 쥔 것이다.
    @State private var grab: Grab?

    @State private var camera = PerspectiveCamera()
    /// 보드와 차가 사는 곳. 변환이 없어서 여기 좌표가 곧 `BoardGeometry` 좌표다.
    @State private var world = Entity()
    /// 갈 수 있는 칸 표시. 차를 집을 때만 채워진다.
    @State private var highlights = Entity()

    init(model: PuzzleModel, viewport: ViewportSettings) {
        self.model = model
        self.viewport = viewport
        _azimuth = State(initialValue: viewport.azimuth)
        _elevation = State(initialValue: viewport.elevation)
    }

    var body: some View {
        // `body`에서 보드를 읽어야 관찰이 걸린다. `update` 안에서만 읽으면
        // 차가 움직여도 화면이 갱신되지 않는다. **국면도 마찬가지다** —
        // 여기서 안 읽으면 판이 풀려도 목표차가 안 나간다.
        let board = model.board
        let phase = model.phase

        // 카메라 거리를 뷰 크기에서 계산한다. iPhone 세로·iPad 가로·Mac 창이 비율이 다 달라서
        // 거리를 상수로 박으면 어딘가에서는 보드가 잘린다.
        GeometryReader { proxy in
            RealityView { content in
                buildWorld(board)
                content.add(world)
                content.add(makeLights())

                // 화각을 좁게 잡아야 원근 왜곡이 줄면서 "작은 모형"으로 읽힌다.
                // 1단계에서 확인한 값이다.
                camera.camera.fieldOfViewInDegrees = Self.fieldOfView
                camera.camera.fieldOfViewOrientation = .vertical
                content.add(camera)
                aimCamera(in: proxy.size)
            } update: { _ in
                aimCamera(in: proxy.size)
                syncVehicles(board, phase: phase)
            }
            .gesture(push.exclusively(before: orbit))
            // 두 번 두드리면 처음 각도로. 돌리다 방향을 잃었을 때 돌아올 곳이 있어야 한다.
            .onTapGesture(count: 2) { resetView() }
            // 판을 나가는 순간(목록으로, 다른 판으로) 지금 각도를 적어 둔다.
            // 화면고정과는 별개의 저장이다 — 이건 잠금 여부와 무관하게 항상 켜져 있다.
            .onDisappear { viewport.saveAngle(azimuth: azimuth, elevation: elevation) }
        }
    }

    // MARK: - 차 밀기

    /// 쥔 차와, 쥔 순간의 기준값들.
    ///
    /// 기준을 쥘 때 한 번만 재고 그 뒤로는 차이만 쓴다 — 매 프레임 다시 재면
    /// 차가 손가락을 앞질러 미끄러지면서 점점 어긋난다.
    private struct Grab {
        let vehicleID: Int
        let orientation: Orientation
        /// 쥐기 전 차가 있던 자리.
        let base: SIMD3<Float>
        /// 쥔 순간 손가락이 찍은 지점의 축 좌표.
        let anchor: Float
        /// 지금 갈 수 있는 거리. 규칙은 `Board.movementRange`가 정한다.
        let range: ClosedRange<Int>
        /// 지금까지 민 거리(칸 단위, 소수 포함).
        var steps: Float = 0
    }

    /// 차 위에서 시작한 드래그. 차를 놓인 방향으로 민다.
    ///
    /// `minimumDistance`가 0이라 손이 닿는 순간 차가 떠오른다 —
    /// 10픽셀을 움직여야 반응하면 "집혔나?" 싶어 한 번 더 누르게 된다.
    private var push: some Gesture {
        DragGesture(minimumDistance: 0)
            .targetedToAnyEntity()
            .onChanged { value in
                guard var current = grab ?? beginGrab(value) else { return }
                guard let point = planePoint(value.location, using: value) else { return }

                let axis = current.orientation == .horizontal ? point.x : point.z
                let travel = (axis - current.anchor) / BoardGeometry.cellSize
                // 벽이나 다른 차에 닿으면 딱 멈춘다. 규칙이 몸으로 읽히게 하는 게 요점이다.
                current.steps = min(
                    max(travel, Float(current.range.lowerBound)),
                    Float(current.range.upperBound)
                )

                slide(current)
                grab = current
            }
            .onEnded { _ in endGrab() }
    }

    /// 쥘 수 있으면 쥐고 연출을 켠다. 쥔 것을 돌려주되 상태에는 쓰지 않는다 —
    /// 같은 호출 안에서 방금 쓴 `@State`를 되읽는 걸 피하려는 것이다.
    private func beginGrab(_ value: EntityTargetValue<DragGesture.Value>) -> Grab? {
        // 탈출 연출 중이거나 이미 끝난 판에서는 아무 차도 안 잡힌다.
        // 여기서 막으면 차 위에서 시작한 드래그가 아무 일도 안 한다 — `push`가 이미 성립해서
        // `orbit`에 넘어가지 않기 때문이다. 빈 곳을 끌면 그대로 시점이 돈다.
        guard model.acceptsInput else { return nil }

        guard let root = vehicleRoot(of: value.entity),
              let id = VehicleModel.vehicleID(fromName: root.name),
              let vehicle = model.board.vehicle(id: id),
              let point = planePoint(value.startLocation, using: value)
        else { return nil }

        let range = model.board.movementRange(of: id)
        VehicleModel.setGrabbed(true, on: root)
        MoveHighlight.show(
            for: vehicle,
            range: range,
            color: VehicleModel.color(of: vehicle, levelName: model.level.name),
            in: highlights
        )

        return Grab(
            vehicleID: id,
            orientation: vehicle.orientation,
            base: BoardGeometry.center(of: vehicle),
            anchor: vehicle.orientation == .horizontal ? point.x : point.z,
            range: range
        )
    }

    /// 쥔 차를 지금 민 만큼 옮긴다. 칸에 맞추지 않는다 — 손가락에 붙어 있어야 한다.
    private func slide(_ grab: Grab) {
        guard let entity = vehicleEntity(grab.vehicleID) else { return }
        let axis: SIMD3<Float> = grab.orientation == .horizontal ? [1, 0, 0] : [0, 0, 1]
        entity.position = grab.base + axis * (grab.steps * BoardGeometry.cellSize)
    }

    /// 손을 떼면 가장 가까운 칸으로 스냅하고 한 수로 굳힌다.
    ///
    /// 반올림해도 못 가는 칸이 나오지 않는다 — 미는 동안 이미 범위 안에 가둬 뒀다.
    /// 0칸이면 수가 아니다. 그때도 `grab`을 비우는 것만으로 `syncVehicles`가 제자리로 돌려놓는다.
    private func endGrab() {
        guard let grab else { return }

        MoveHighlight.clear(highlights)
        if let entity = vehicleEntity(grab.vehicleID) {
            VehicleModel.setGrabbed(false, on: entity)
        }

        let steps = Int(grab.steps.rounded())
        self.grab = nil
        if steps != 0 {
            model.play(Move(vehicleID: grab.vehicleID, steps: steps))
        }
    }

    // MARK: - 화면 좌표 → 보드 좌표

    /// 손가락 광선을 받아낼 평면의 높이. 차 몸통 한가운데쯤이다.
    ///
    /// 바닥(`surfaceY`)에 받으면 차 지붕을 짚었을 때 광선이 차 뒤쪽 바닥에 떨어져
    /// 쥔 지점이 손가락에서 밀려난다. 차이만 쓰기 때문에 정확할 필요는 없고, 가까우면 된다.
    private static let dragPlaneY = BoardGeometry.surfaceY + 0.013

    /// 화면의 한 점이 보드 평면의 어디인지.
    ///
    /// `unproject`가 아니라 광선을 직접 받는다 — 평면을 4x4 행렬로 넘기는 규약이
    /// 어느 축을 법선으로 보는지 문서에 안 적혀 있어서, 여기서는 y가 법선이라고 못 박는 편이 안전하다.
    private func planePoint(
        _ point: CGPoint,
        using value: EntityTargetValue<DragGesture.Value>
    ) -> SIMD3<Float>? {
        guard let ray = value.ray(through: point, in: .local, to: .scene) else { return nil }
        // 시선이 평면과 거의 나란하면 교점이 무한대로 튄다.
        guard abs(ray.direction.y) > 0.0001 else { return nil }

        let t = (Self.dragPlaneY - ray.origin.y) / ray.direction.y
        guard t > 0 else { return nil }
        return ray.origin + ray.direction * t
    }

    /// 짚힌 엔티티에서 차 루트를 되찾는다.
    /// 집기 판정은 루트가 받지만, 히트 결과가 자식으로 올 수도 있어 위로 거슬러 올라간다.
    private func vehicleRoot(of entity: Entity) -> Entity? {
        var node: Entity? = entity
        while let current = node {
            if VehicleModel.vehicleID(fromName: current.name) != nil { return current }
            node = current.parent
        }
        return nil
    }

    private func vehicleEntity(_ id: Int) -> Entity? {
        world.findEntity(named: VehicleModel.name(forVehicleID: id))
    }

    // MARK: - 카메라

    /// 빈 곳에서 시작한 드래그. 시점을 돌린다.
    ///
    /// **화면고정이 켜져 있으면 아무 일도 안 한다** — 제스처 자체는 여전히 성립하지만
    /// (그래야 `push`가 없는 자리에서 손가락을 계속 받아 준다) 각도를 바꾸지 않는다.
    private var orbit: some Gesture {
        DragGesture()
            .onChanged { value in
                guard !viewport.locked else { return }

                let anchor = anchorAngles ?? SIMD2(azimuth, elevation)
                if anchorAngles == nil { anchorAngles = anchor }

                azimuth = anchor.x - Float(value.translation.width) * 0.008
                // 바닥 아래로 파고들거나 정수리를 넘어가지 않게 막는다.
                elevation = min(max(anchor.y + Float(value.translation.height) * 0.008, 0.18), 1.45)
            }
            .onEnded { _ in
                anchorAngles = nil
                // 시점을 돌릴 때마다 바로 적어 둔다 — 판을 나갈 때 한 번만 저장하면
                // 앱이 갑자기 꺼졌을 때(`onDisappear`가 안 불릴 때) 마지막 각도를 놓친다.
                viewport.saveAngle(azimuth: azimuth, elevation: elevation)
            }
    }

    private static let fieldOfView: Float = 26

    /// 보드가 **어느 각도로 돌아가도** 화면에 들어오는 거리.
    ///
    /// 세로 화각이 고정이므로 보이는 높이는 거리에만, 보이는 폭은 거기에 화면 비율을 곱한 만큼이다.
    /// 둘 다 만족해야 하니 좁은 쪽이 거리를 정한다 — iPhone 세로처럼 홀쭉한 화면에서 더 물러난다.
    private static func distance(fitting size: CGSize) -> Float {
        // 받침이 정사각형이라 45도로 돌렸을 때 실루엣이 가장 넓다 — 그때의 대각선에 맞춘다.
        // 각도에 따라 거리를 바꾸면 더 꽉 채울 수 있지만, 돌릴 때마다 확대·축소돼서 어지럽다.
        let extent = BoardGeometry.plinthWidth * 1.42
        let halfAngle = fieldOfView * .pi / 360
        let aspect = Float(max(size.width, 1) / max(size.height, 1))
        return extent / (2 * tan(halfAngle) * min(aspect, 1))
    }

    private func aimCamera(in size: CGSize) {
        let radius = Self.distance(fitting: size)
        let focus = SIMD3<Float>(0, BoardGeometry.surfaceY, 0)

        let eye = SIMD3<Float>(
            x: radius * cos(elevation) * sin(azimuth),
            y: radius * sin(elevation),
            z: radius * cos(elevation) * cos(azimuth)
        )
        camera.look(at: focus, from: focus + eye, relativeTo: nil)
    }

    private func resetView() {
        guard !viewport.locked else { return }
        azimuth = ViewportSettings.defaultAzimuth
        elevation = ViewportSettings.defaultElevation
        viewport.saveAngle(azimuth: azimuth, elevation: elevation)
    }

    // MARK: - 씬

    private func buildWorld(_ board: Board) {
        world.addChild(BoardStage.make(exitRow: board.exitRow))
        for vehicle in board.vehicles {
            world.addChild(VehicleModel.make(vehicle, levelName: model.level.name))
        }
        world.addChild(highlights)
    }

    /// 보드가 말하는 자리로 차를 데려다 놓는다.
    ///
    /// **지금 쥔 차는 건드리지 않는다** — 그 차는 손가락이 몰고 있다.
    /// 이미 제자리인 차도 넘긴다. 시점을 돌릴 때마다 이 함수가 불리는데,
    /// 매번 애니메이션을 새로 걸면 차가 영원히 목적지에 못 닿는다.
    /// 판이 풀리면 **목표차만 보드 밖으로 보낸다.** 규칙상 승리는 "끝 칸 도달"이지만
    /// 화면에서는 빠져나가야 탈출로 읽힌다 — 보드는 그대로 두고 이 차의 목적지만 밖으로 옮긴다.
    /// 나가는 건 가속(`easeIn`)이라야 떠나는 것처럼 보인다. 감속하면 주차하는 것처럼 보인다.
    private func syncVehicles(_ board: Board, phase: PuzzleModel.Phase) {
        for vehicle in board.vehicles where vehicle.id != grab?.vehicleID {
            guard let entity = vehicleEntity(vehicle.id) else { continue }

            let escaping = phase != .playing && vehicle.isTarget
            let target = escaping
                ? BoardGeometry.escapedCenter(of: vehicle)
                : BoardGeometry.center(of: vehicle)
            guard simd_distance(entity.position, target) > 0.0002 else { continue }

            var transform = entity.transform
            transform.translation = target
            entity.move(
                to: transform,
                relativeTo: entity.parent,
                duration: escaping ? PuzzleModel.escapeDuration : 0.18,
                timingFunction: escaping ? .easeIn : .easeOut
            )
        }
    }

    /// 왼쪽 위에서 들어오는 키라이트 + 반대편 넓은 필.
    /// 카메라를 돌려도 빛은 월드에 붙박여 있어서 각도마다 다른 얼굴이 나온다.
    ///
    /// **흰 무대에서는 빛이 곧 형태다.** 받침도 바닥도 차 지붕도 흰색이라 면을 갈라 주는 게
    /// 명암밖에 없다. 그래서 키를 살짝 따뜻하게, 필을 살짝 차게 둔다 — 색기를 더 넣으면
    /// 흰 것들이 물들어서 "흰색"이 아니게 되고, 아예 빼면 덩어리가 평평해진다.
    private func makeLights() -> Entity {
        let rig = Entity()

        let key = DirectionalLight()
        key.light.intensity = 4600
        key.light.color = Diorama.keyLight.platform
        // 방향광 그림자는 끈다. 이 크기·이 화각에서는 섀도맵 해상도가 모자라
        // 차 그림자는 안 나오고 자기 그림자 줄무늬만 낀다 — 이유는 `ShadowDecal`에 적어뒀다.
        // 바닥 그림자는 차마다 깔린 얼룩이 대신한다.
        key.shadow = nil
        key.look(at: .zero, from: [-0.35, 0.60, 0.42], relativeTo: nil)
        rig.addChild(key)

        let fill = DirectionalLight()
        fill.light.intensity = 1400
        fill.light.color = Diorama.fillLight.platform
        fill.look(at: .zero, from: [0.45, 0.25, -0.38], relativeTo: nil)
        rig.addChild(fill)

        return rig
    }
}

#Preview {
    if let level = LevelCatalog.all.first {
        BoardScene(model: PuzzleModel(level: level), viewport: ViewportSettings())
    }
}
