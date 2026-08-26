import RealityKit
import RushHourCore

/// 차 한 대를 3D 덩어리로 만든다.
///
/// 외부 모델 파일을 쓰지 않고 박스와 실린더만 조합한다 —
/// 색·비율을 코드에서 바로 고칠 수 있어서 확인 주기가 짧다.
///
/// 길이는 **항상 +x 방향**으로 만들고, **+x가 앞**이다.
/// 세로 차는 `BoardGeometry.rotation(for:)`으로 돌려 세운다.
///
/// 실루엣이 하나로 읽히게 하는 게 조형의 전부다:
/// 차체 → 유리창 띠 → 지붕을 층으로 쌓고, 유리만 광택을 줘서 층 사이를 갈라 놓는다.
/// 지붕을 흰 덩어리로 얹으면 차 위에 다른 물건이 올라앉은 것처럼 보인다.
/// 차체 실루엣 종류. 색과 마찬가지로 판마다 손으로 지정한다(`LevelPalette.kind(of:in:)`).
///
/// `police`·`fire`는 **색을 스스로 정한다**(`forcedColor`) — 나머지는 `LevelPalette`가 준
/// 판별 색을 그대로 쓴다. 경찰차가 초록이거나 소방차가 보라면 무슨 차인지 알 수 없어서다.
enum VehicleKind {
    case car, truck, bus
    case police, fire

    /// 종류가 색까지 정하는 차라면 그 색. 아니면 nil — 판별 색을 쓴다.
    var forcedColor: DioramaColor? {
        switch self {
        case .car, .truck, .bus: nil
        case .police:            Diorama.paper
        case .fire:              Diorama.cherry
        }
    }
}

@MainActor
enum VehicleModel {

    /// 차 한 대. 보드 위 제 위치에 놓인 채로 나온다.
    ///
    /// 반환된 엔티티의 `name`에 차 id를 박아둔다 — 5단계에서 탭한 엔티티가 어느 차인지 되찾아야 한다.
    /// `levelName`은 색만 고르는 데 쓴다 — 같은 구성이라도 판마다 방해차 색이 다를 수 있어서다.
    static func make(_ vehicle: Vehicle, levelName: String) -> Entity {
        // 루트는 **회전하지 않는다.** 그림자를 빛 반대쪽으로 미는 오프셋이 월드 기준이라,
        // 루트가 돌아가면 세로 차의 그림자만 엉뚱한 쪽으로 밀린다.
        // 회전은 차체(chassis)와 그림자가 각자 진다.
        let root = Entity()
        root.name = name(forVehicleID: vehicle.id)
        root.position = BoardGeometry.center(of: vehicle)

        let chassis = Entity()
        chassis.name = chassisName
        chassis.orientation = BoardGeometry.rotation(for: vehicle.orientation)

        let color = color(of: vehicle, levelName: levelName)
        let (length, width) = BoardGeometry.footprint(of: vehicle)

        // 목표차는 항상 구급차다 — 실루엣만으로 "빼내야 하는 차"가 곧바로 눈에 들어와야 한다.
        // 실루엣이 달라야 길이를 눈으로 세지 않는다. 2칸은 항상 승용차, 3칸은 트럭 아니면 버스
        // (`LevelPalette.kind(of:in:)`가 판마다 정한다).
        if vehicle.isTarget {
            buildAmbulance(on: chassis, length: length, width: width, color: color)
        } else {
            let kind = LevelPalette.kind(of: vehicle, in: levelName)
            // 긴급차는 색이 종류에 딸려 온다 — 판별 색을 무시한다(`VehicleKind.forcedColor`).
            let paint = kind.forcedColor ?? color
            switch kind {
            case .car:
                buildCar(on: chassis, length: length, width: width, color: paint)
            case .truck:
                buildTruck(on: chassis, length: length, width: width, color: paint)
            case .bus:
                buildBus(on: chassis, length: length, width: width, color: paint)
            case .police:
                buildPoliceCar(on: chassis, length: length, width: width, color: paint)
            case .fire:
                buildFireTruck(on: chassis, length: length, width: width, color: paint)
            }
        }

        root.addChild(ShadowDecal.make(for: vehicle))
        root.addChild(chassis)

        // 손가락이 이 차를 집을 수 있게 한다. 집기 판정은 **루트가 받는다** —
        // 차체 조각마다 붙이면 유리창을 짚었는지 바퀴를 짚었는지에 따라 결과가 달라진다.
        root.components.set(InputTargetComponent())
        root.components.set(CollisionComponent(shapes: [pickShape(for: vehicle)]))

        return root
    }

    /// 엔티티 이름 ↔ 차 id. 만드는 쪽과 되찾는 쪽이 같은 규칙을 쓰게 한 곳에 둔다.
    static func name(forVehicleID id: Int) -> String { "vehicle-\(id)" }

    static func vehicleID(fromName name: String) -> Int? {
        name.hasPrefix("vehicle-") ? Int(name.dropFirst("vehicle-".count)) : nil
    }

    /// 차 색. 조형과 "갈 수 있는 칸" 표시가 같은 색을 써야 둘이 한 차로 읽힌다.
    /// 실제 배정은 `LevelPalette`가 한다 — 판마다 손으로 지정한 색이 있으면 그걸 쓴다.
    ///
    /// **긴급차는 여기서도 종류 색이 이긴다.** 안 그러면 흰 경찰차를 집었을 때 판별 색으로
    /// 칸이 밝아져서 차와 길이 다른 색이 되고, 둘이 한 차로 안 읽힌다.
    static func color(of vehicle: Vehicle, levelName: String) -> DioramaColor {
        if !vehicle.isTarget,
           let forced = LevelPalette.kind(of: vehicle, in: levelName).forcedColor {
            return forced
        }
        return LevelPalette.color(of: vehicle, in: levelName)
    }

    // MARK: - 집기

    private static let chassisName = "chassis"

    /// 집힌 차가 떠오르는 높이.
    private static let lift: Float = 0.005

    /// 떠오른 차의 그림자가 넓어지는 비율.
    private static let liftShadowScale: Float = 1.18

    /// 집었다·놓았다를 몸으로 보여준다 — 차가 떠오르고 그림자가 같이 넓어진다.
    ///
    /// **그림자를 같이 키우지 않으면 차가 뜬 게 아니라 그냥 커진 것처럼 보인다.**
    /// 높이는 그림자 크기로 읽히지, 화면에서 몇 픽셀 올라갔는지로는 안 읽힌다.
    static func setGrabbed(_ grabbed: Bool, on root: Entity) {
        if let chassis = root.findEntity(named: chassisName) {
            var transform = chassis.transform
            transform.translation.y = grabbed ? lift : 0
            chassis.move(to: transform, relativeTo: root, duration: 0.16, timingFunction: .easeOut)
        }

        if let shadow = root.findEntity(named: ShadowDecal.name) {
            var transform = shadow.transform
            let scale: Float = grabbed ? liftShadowScale : 1
            transform.scale = [scale, 1, scale]
            shadow.move(to: transform, relativeTo: root, duration: 0.16, timingFunction: .easeOut)
        }
    }

    /// 손가락이 이 차를 집었는지 판정하는 도형.
    ///
    /// **차체 실루엣이 아니라 칸 크기 그대로다.** 조형에 맞추면 차 사이 틈(`vehicleInset`)과
    /// 보닛 위가 아무것도 안 잡히는 죽은 구역이 된다 — 눈에는 차가 있는데 손에는 안 잡힌다.
    ///
    /// 루트는 회전하지 않으므로(`make` 참고) 여기서 방향에 맞춰 가로·세로를 바꾼다.
    /// 높이를 실제 차보다 넉넉히 잡는 건 낮은 각도에서 지붕만 보일 때도 집히게 하려는 것이다.
    private static func pickShape(for vehicle: Vehicle) -> ShapeResource {
        let along = Float(vehicle.length) * BoardGeometry.cellSize
        let across = BoardGeometry.cellSize
        // 제일 높은 차(소방차 화물칸 위에 누운 사다리)보다 넉넉히 위로 올라와야 한다 —
        // 집으면 차가 `lift`만큼 더 떠오르는 것까지 포함해서 잡는다.
        let height: Float = 0.07

        let size: SIMD3<Float> = vehicle.orientation == .horizontal
            ? [along, height, across]
            : [across, height, along]

        // 루트가 타일 윗면에 있으므로, 상자 바닥이 받침 높이에 오도록 내린다.
        return ShapeResource.generateBox(size: size)
            .offsetBy(translation: [0, height / 2 - BoardGeometry.surfaceY, 0])
    }

    // MARK: - 공통 치수

    /// 바닥에 닿는 높이. 차체는 이만큼 떠 있고 그 아래를 바퀴가 채운다.
    private static let ride: Float = 0.003
    private static let wheelRadius: Float = 0.0082

    // MARK: - 승용차

    /// 낮은 차체 + 유리창 띠 + 지붕. 캐빈을 뒤로 밀어 앞쪽에 보닛을 남긴다.
    private static func buildCar(on root: Entity, length: Float, width: Float, color: DioramaColor) {
        let bodyHeight: Float = 0.017

        let body = ModelEntity(
            mesh: .generateBox(width: length, height: bodyHeight, depth: width, cornerRadius: 0.0085),
            materials: [color.mattePlastic]
        )
        body.position.y = ride + bodyHeight / 2
        root.addChild(body)

        // 캐빈을 뒤(−x)로 밀면 앞이 길어져 보닛이 생긴다. 앞뒤가 같으면 상자로 보인다.
        addCabin(
            to: root,
            baseY: ride + bodyHeight,
            length: length * 0.45,
            width: width,
            offsetX: -length * 0.10,
            glassHeight: 0.0105,
            roofHeight: 0.0045,
            color: color
        )

        addHeadlights(to: root, atX: length / 2, y: ride + bodyHeight * 0.62, width: width)
        addWheels(to: root, atX: [-length * 0.29, length * 0.29], width: width)
    }

    // MARK: - 트럭

    /// 앞쪽 운전석 + 뒤쪽 높은 화물칸, 그리고 둘을 잇는 아래 프레임.
    ///
    /// 트럭을 짓고 나온 치수. 소방차가 사다리와 경광등을 여기 얹는다 —
    /// 값을 다시 계산하게 두면 화물칸을 조금 손볼 때마다 사다리가 조용히 어긋난다.
    struct TruckLayout {
        /// 화물칸 윗면 패널의 윗면. 사다리가 여기 눕는다.
        let deckY: Float
        let deckCenterX: Float
        let deckLength: Float
        /// 운전석 지붕 윗면. 경광등이 여기 올라앉는다.
        let cabRoofY: Float
        let cabCenterX: Float
    }

    /// 화물칸은 **차체와 같은 색**이다. 예전엔 밝게 띄웠는데, 트럭에서 제일 큰 덩어리라
    /// 그걸 흐리면 무슨 색 차인지 알아볼 수 없었다. 대신 윗면 패널만 밝혀 덩어리를 나눈다.
    @discardableResult
    private static func buildTruck(
        on root: Entity,
        length: Float,
        width: Float,
        color: DioramaColor
    ) -> TruckLayout {
        // 몸통을 통째로 이만큼 키운다. **화물칸만 키우면 안 된다** — 운전석이 눌린 것처럼 보이고
        // 캐빈 유리 띠가 얇아져서 위에서 봤을 때 창문이 사라진다.
        // 바퀴와 차고(`ride`)는 그대로다. 바퀴까지 키우면 차선(칸)을 넘고, 차고는 원래 트럭이 더 높다.
        let heightScale: Float = 1.2

        // 운전석 : 화물칸 = **1 : 3**. 짧은 코에 긴 짐칸이 트럭의 옆모습이다 —
        // 1:2쯤으로 두면 운전석이 커서 밴처럼 보인다.
        // 사이 틈은 길이의 3.5%이고, 남은 96.5%를 1:3으로 가른다.
        let cabLength = length * 0.241
        // 둘을 붙이면 한 덩어리로 보이고, 벌리면 따로 노는 상자 두 개가 된다.
        // 아래 프레임이 이어 주니 이 정도 틈이면 된다.
        let cargoLength = length * 0.724
        let cabCenterX = length / 2 - cabLength / 2
        let cargoCenterX = -length / 2 + cargoLength / 2

        // 아래 프레임이 운전석과 화물칸을 하나로 묶는다. 없으면 상자 두 개가 나란히 선 것처럼 보인다.
        let frameHeight: Float = 0.007 * heightScale
        let frame = ModelEntity(
            mesh: .generateBox(width: length, height: frameHeight, depth: width * 0.9, cornerRadius: 0.003),
            materials: [color.darkened(0.22).mattePlastic]
        )
        frame.position.y = ride + frameHeight / 2
        root.addChild(frame)

        // 운전석: 승용차와 같은 방식으로 유리창 띠를 두른다.
        let cabBodyHeight: Float = 0.013 * heightScale
        let cabBody = ModelEntity(
            mesh: .generateBox(width: cabLength, height: cabBodyHeight, depth: width, cornerRadius: 0.006),
            materials: [color.mattePlastic]
        )
        cabBody.position = [cabCenterX, ride + frameHeight + cabBodyHeight / 2, 0]
        root.addChild(cabBody)

        let cabRoofY = addCabin(
            to: root,
            baseY: ride + frameHeight + cabBodyHeight,
            length: cabLength * 0.86,
            width: width,
            offsetX: cabCenterX - cabLength * 0.03,
            glassHeight: 0.011 * heightScale,
            roofHeight: 0.0045 * heightScale,
            color: color
        )

        // 화물칸: 운전석 지붕보다 조금 높아야 트럭으로 읽힌다.
        let cargoHeight: Float = 0.033 * heightScale
        let cargo = ModelEntity(
            mesh: .generateBox(width: cargoLength, height: cargoHeight, depth: width, cornerRadius: 0.005),
            materials: [color.mattePlastic]
        )
        cargo.position = [cargoCenterX, ride + frameHeight + cargoHeight / 2, 0]
        root.addChild(cargo)

        // 윗면 패널. 큰 면이 통짜로 남으면 밋밋해서 여기만 밝힌다.
        let lidHeight = 0.004 * heightScale
        let lidLength = cargoLength * 0.9
        let lid = ModelEntity(
            mesh: .generateBox(
                width: lidLength,
                height: lidHeight,
                depth: width * 0.9,
                cornerRadius: 0.002
            ),
            materials: [color.lightened(0.3).mattePlastic]
        )
        lid.position = [cargoCenterX, ride + frameHeight + cargoHeight, 0]
        root.addChild(lid)

        addHeadlights(to: root, atX: length / 2, y: ride + frameHeight + cabBodyHeight * 0.5, width: width)
        // 앞바퀴 하나, 뒷바퀴 둘 — 트럭 축 배치를 흉내낸다.
        // 앞바퀴는 짧아진 운전석 한가운데(길이의 0.38쯤) 아래로 당겨 둔다. 예전 자리(0.33)는
        // 운전석 뒤끝에 걸려서 바퀴가 화물칸 밑에서 튀어나온 것처럼 보인다.
        addWheels(to: root, atX: [-length * 0.32, -length * 0.06, length * 0.37], width: width)

        return TruckLayout(
            deckY: ride + frameHeight + cargoHeight + lidHeight / 2,
            deckCenterX: cargoCenterX,
            deckLength: lidLength,
            cabRoofY: cabRoofY,
            cabCenterX: cabCenterX
        )
    }

    // MARK: - 버스

    /// 트럭과 반대로 **단이 없는 통짜 몸통**이다. 운전석·화물칸으로 층이 갈리는 트럭과 달리
    /// 버스는 앞부터 뒤까지 같은 높이라, 유리창 띠도 한 군데(앞) 대신 거의 전체 길이를
    /// 두른다 — 위에서 보면 차 전체를 감싸는 가늘고 긴 창 띠 하나로 트럭과 갈린다.
    ///
    /// **뒷면을 따로 세우지 않는다.** 처음엔 대부분을 둥근 조각으로 만들고 맨 뒤에만 각진
    /// 조각을 얹어 수직으로 세웠는데(플린스 출구를 파는 것과 같은 요령), 둥근 조각과 각진
    /// 조각이 만나는 자리에 인공적인 이음매가 생겼다 — 매끈하다가 갑자기 뚝 잘린 자리가
    /// 눈에 띄었다. 대신 몸통 전체를 **모서리만 작게 둥글린 상자 하나**로 만든다 —
    /// 트럭 화물칸(`cornerRadius: 0.005`)과 같은 정도로만 둥글이면, 승용차만큼 부드럽게
    /// 깎이지도 않고(리무진처럼 안 보인다) 완전히 각지지도 않는다(이음매가 없다).
    private static func buildBus(on root: Entity, length: Float, width: Float, color: DioramaColor) {
        // 트럭 화물칸(0.033 * 1.2 ≈ 0.04)에 가깝게 높였다 — 낮으면 리무진처럼 길고 납작해 보인다.
        let bodyHeight: Float = 0.034

        let body = ModelEntity(
            mesh: .generateBox(width: length, height: bodyHeight, depth: width, cornerRadius: 0.005),
            materials: [color.mattePlastic]
        )
        body.position.y = ride + bodyHeight / 2
        root.addChild(body)

        // 유리·지붕은 승용차의 짧은 캐빈(`addCabin`, 45%·가운데)처럼 앞뒤로 고르게 줄이지
        // 않는다 — 그러면 몸통·유리·지붕 세 층의 뒷면이 층마다 한 걸음씩 물러나 계단으로
        // 보인다. 세 층 다 **뒷면을 몸통 뒷면에 맞추고 앞쪽에서만 줄인다** — 층이 좁아지는
        // 자리가 전부 앞(범퍼 쪽)으로 몰려서, 뒤에서 보면 세 층이 한 줄로 딱 떨어진다.
        //
        // **앞쪽으로 몰아준 만큼 길이도 늘려야 한다.** 원래(가운데 정렬) 비율 그대로 두고
        // 위치만 옮기면, 앞뒤로 나뉘어 있던 계단 폭이 전부 앞으로 합쳐져 두 배로 길어진다.
        // 원래(승용차 캐빈과 같은 비율: 몸통의 88%, 지붕은 그 캐빈의 86%) 설계가 앞뒤로
        // 나눠 가졌던 여유 중 **앞쪽 몫만** 그대로 물려받는다.
        let glassHeight: Float = 0.013
        let roofHeight: Float = 0.006

        let oldCabinLength = length * 0.88 // 예전(가운데 정렬) 캐빈 길이 — 계단 폭을 셈하는 기준
        let oldRoofLength = oldCabinLength * 0.86 // 예전 지붕 길이 — 위와 같은 이유

        let glassFrontInset = (length - oldCabinLength) / 2
        let glassLength = length - glassFrontInset
        let glassOffsetX = -length / 2 + glassLength / 2
        let glass = ModelEntity(
            mesh: .generateBox(width: glassLength, height: glassHeight, depth: width * 0.82, cornerRadius: 0.003),
            materials: [Diorama.glass.glossyPlastic]
        )
        glass.position = [glassOffsetX, ride + bodyHeight + glassHeight / 2, 0]
        root.addChild(glass)

        let roofFrontInset = glassFrontInset + (oldCabinLength - oldRoofLength) / 2
        let roofLength = length - roofFrontInset
        let roofOffsetX = -length / 2 + roofLength / 2
        let roof = ModelEntity(
            mesh: .generateBox(width: roofLength, height: roofHeight, depth: width * 0.72, cornerRadius: roofHeight * 0.48),
            materials: [color.mattePlastic]
        )
        roof.position = [roofOffsetX, ride + bodyHeight + glassHeight + roofHeight / 2, 0]
        root.addChild(roof)

        addHeadlights(to: root, atX: length / 2, y: ride + bodyHeight * 0.6, width: width)
        // 버스는 트럭과 달리 축 배치가 대칭이다 — 앞뒤로 치우친 트럭 축과 대비된다.
        addWheels(to: root, atX: [-length * 0.32, length * 0.32], width: width)
    }

    // MARK: - 소방차

    /// 트럭 위에 **흰 사다리**를 눕히고 운전석 지붕에 경광등을 얹는다.
    ///
    /// **소방차를 갈라 주는 건 색이 아니라 이 사다리다.** 조명이 `cherry`를 크게 들어 올려서
    /// 화면에서는 목표차 기본색 `tomato`와 밝기가 거의 같아진다 — 명도로 벌리려던 계획은
    /// 통하지 않았고, 무늬가 혼자 다 하고 있다. 위에서 내려다보면 흰 격자를 인 3칸이라
    /// 무늬 없는 매끈한 차들과 곧바로 갈린다.
    ///
    /// 한 판에 여럿 두면 사다리가 특징이 아니라 배경이 된다 — 배치 규칙은
    /// `LevelPalette.fireVehicles`에 적어 뒀다.
    private static func buildFireTruck(
        on root: Entity,
        length: Float,
        width: Float,
        color: DioramaColor
    ) {
        let truck = buildTruck(on: root, length: length, width: width, color: color)
        addLadder(to: root, on: truck, width: width)
        // 차체와 같은 `cherry`를 그대로 쓰면 지붕 위에서 묻힌다 — 흰 쪽으로 살짝 밀어
        // 분홍빛이 돌게 하면 같은 "빨강" 계열이면서도 차체와 갈린다.
        let sirenRed = Diorama.cherry.lightened(0.3)
        addSiren(
            to: root,
            atX: truck.cabCenterX,
            topY: truck.cabRoofY,
            width: width,
            colors: (sirenRed, Diorama.paper, sirenRed)
        )
    }

    /// 화물칸 패널 위에 누운 사다리 — 레일 둘과 가로대.
    ///
    /// 가로대 수를 길이에서 뽑는다. 개수를 상수로 박으면 3칸이 아닌 소방차에서 간격이 무너진다.
    private static func addLadder(to root: Entity, on truck: TruckLayout, width: Float) {
        let rail = Diorama.paper.darkened(0.06)
        let ladderLength = truck.deckLength * 0.94
        let reach = width * 0.26
        let y = truck.deckY + 0.0012

        for side in [Float(-1), 1] {
            let bar = ModelEntity(
                mesh: .generateBox(
                    width: ladderLength,
                    height: 0.0024,
                    depth: 0.0035,
                    cornerRadius: 0.0011
                ),
                materials: [rail.mattePlastic]
            )
            bar.position = [truck.deckCenterX, y, side * reach]
            root.addChild(bar)
        }

        // 가로대는 레일보다 얕게 둔다. 같은 높이면 격자가 아니라 통짜 판으로 뭉친다.
        let rungs = 7
        let step = ladderLength / Float(rungs)
        for index in 0..<rungs {
            let rung = ModelEntity(
                mesh: .generateBox(
                    width: 0.0028,
                    height: 0.0016,
                    depth: reach * 2,
                    cornerRadius: 0.0007
                ),
                materials: [rail.mattePlastic]
            )
            let offset = (Float(index) + 0.5) * step - ladderLength / 2
            rung.position = [truck.deckCenterX + offset, y - 0.0002, 0]
            root.addChild(rung)
        }
    }

    // MARK: - 경찰차

    /// 흰 승용차에 **보닛과 트렁크만 다른 색으로** 칠한다.
    ///
    /// 위에서 내려다보면 파랑 · 유리 · 흰 지붕 · 유리 · 파랑의 다섯 켜가 된다 —
    /// 무늬가 이렇게 또렷한 차는 판에 하나도 없어서 멀리서도 바로 집힌다.
    /// 옆구리의 흰 문짝은 위에서 안 보이지만 안 보여도 상관없다, 지붕만으로 이미 갈라진다.
    ///
    /// **처음엔 흑백 순찰차로 짰다가 렌더해 보고 물렀다** — 검은 판이 검은 타일에 묻혀서
    /// 차 앞뒤가 사라지고 흰 몸통만 두 토막으로 남았다(`Diorama.patrol` 참고).
    ///
    /// **헤드라이트와 휠캡을 어둡게 바꿔 끼우는 게 필수다.** 둘 다 원래 `paper`라
    /// 흰 몸통에 그대로 박으면 통째로 사라진다.
    private static func buildPoliceCar(
        on root: Entity,
        length: Float,
        width: Float,
        color: DioramaColor
    ) {
        let bodyHeight: Float = 0.017
        let corner: Float = 0.0085

        let body = ModelEntity(
            mesh: .generateBox(width: length, height: bodyHeight, depth: width, cornerRadius: corner),
            materials: [color.mattePlastic]
        )
        body.position.y = ride + bodyHeight / 2
        root.addChild(body)

        // 캐빈 자리는 승용차와 같다. 보닛·트렁크가 그 앞뒤를 나눠 갖는다.
        let cabinLength = length * 0.45
        let cabinCenterX = -length * 0.10
        let cabinFront = cabinCenterX + cabinLength / 2
        let cabinBack = cabinCenterX - cabinLength / 2

        // **판을 차체 윗면의 평평한 부분 안에 가둔다.** 모서리를 둥글린 상자라 윗면에서
        // 실제로 평평한 곳은 사방으로 반지름만큼 좁다 — 그걸 넘기면 판이 둥근 어깨 위로
        // 삐져나와 허공에 뜨고, 화면에서는 차가 아니라 **바닥에 놓인 판때기**로 보인다.
        let deck = width - corner * 2
        let topY = ride + bodyHeight

        addPanel(to: root, from: cabinFront, to: length / 2 - corner, depth: deck, topY: topY)
        addPanel(to: root, from: -length / 2 + corner, to: cabinBack, depth: deck, topY: topY)

        let roofY = addCabin(
            to: root,
            baseY: topY,
            length: cabinLength,
            width: width,
            offsetX: cabinCenterX,
            glassHeight: 0.0105,
            roofHeight: 0.0045,
            color: color
        )
        addSiren(
            to: root,
            atX: cabinCenterX,
            topY: roofY,
            width: width,
            colors: (Diorama.cherry, Diorama.paper, Diorama.navy)
        )

        addHeadlights(to: root, atX: length / 2, y: ride + bodyHeight * 0.62, width: width, onWhite: true)
        addWheels(
            to: root,
            atX: [-length * 0.29, length * 0.29],
            width: width,
            capColor: Diorama.trimOnWhite
        )
    }

    /// 차체 윗면에 얹는 판 — 보닛과 트렁크.
    ///
    /// 차체 윗면에 **걸치게** 둔다. 딱 맞춰 얹으면 같은 높이 두 면이 z-파이팅으로 지글거리고,
    /// 띄우면 판이 차 위에 뜬 별도 조각으로 보인다. 반쯤 파묻으면 칠한 것으로 읽힌다.
    private static func addPanel(
        to root: Entity,
        from startX: Float,
        to endX: Float,
        depth: Float,
        topY: Float
    ) {
        let span = endX - startX
        guard span > 0 else { return }

        let panel = ModelEntity(
            mesh: .generateBox(
                width: span,
                height: 0.0016,
                depth: depth,
                cornerRadius: 0.0007
            ),
            materials: [Diorama.patrol.mattePlastic]
        )
        panel.position = [(startX + endX) / 2, topY, 0]
        root.addChild(panel)
    }

    // MARK: - 구급차 (목표차 전용)

    /// 승용차보다 각지고 높은, 짧고 뭉툭한 승합차 몸통. 앞머리만 남기고 나머지를 전부
    /// 캐빈으로 채워 트럭·버스와도 승용차와도 다른 실루엣을 만든다 — 목표차는 판마다
    /// 위치가 바뀌어도 이 모양 하나로 곧장 눈에 띄어야 한다.
    private static func buildAmbulance(on root: Entity, length: Float, width: Float, color: DioramaColor) {
        // 승용차(0.017)보다 높고 각져야("cornerRadius"를 승용차 절반으로) 승합차로 읽힌다.
        let bodyHeight: Float = 0.023

        let body = ModelEntity(
            mesh: .generateBox(width: length, height: bodyHeight, depth: width, cornerRadius: 0.004),
            materials: [color.mattePlastic]
        )
        body.position.y = ride + bodyHeight / 2
        root.addChild(body)

        // 캐빈이 몸통 대부분을 덮고 앞머리만 짧게 남는다 — 승용차 캐빈(45%)보다 훨씬 길게
        // 잡아야 세단이 아니라 뭉툭한 승합차로 보인다.
        let cabinLength = length * 0.7
        let cabinOffsetX = -length * 0.12
        let glassHeight: Float = 0.007
        let roofHeight: Float = 0.007
        addCabin(
            to: root,
            baseY: ride + bodyHeight,
            length: cabinLength,
            width: width,
            offsetX: cabinOffsetX,
            glassHeight: glassHeight,
            roofHeight: roofHeight,
            color: color
        )

        addRedCross(to: root, atX: -length * 0.05, y: ride + bodyHeight * 0.55, width: width)

        // 사이렌은 지붕 위에 있어야 한다 — 지붕은 `addCabin` 안에서 캐빈 길이의 86%로
        // 줄어들므로(`addCabin` 참고) 그 앞쪽 끝 안쪽에 자리를 잡아야 지붕 밖으로 안 걸린다.
        let roofFrontEdge = cabinOffsetX + cabinLength * 0.86 / 2
        addSiren(
            to: root,
            atX: roofFrontEdge - 0.012,
            topY: ride + bodyHeight + glassHeight + roofHeight,
            width: width
        )

        addHeadlights(to: root, atX: length / 2, y: ride + bodyHeight * 0.5, width: width)
        addWheels(to: root, atX: [-length * 0.29, length * 0.29], width: width)
    }

    /// 옆면에 붙는 빨간 십자. 좌우(±z)에 하나씩, 판보다 살짝 튀어나오게 붙여 도장처럼 읽히게 한다.
    private static func addRedCross(to root: Entity, atX x: Float, y: Float, width: Float) {
        let armLength: Float = 0.016
        let armThickness: Float = 0.005
        let depth: Float = 0.002
        let cross = Diorama.tomato.mattePlastic

        for side in [Float(-1), 1] {
            let mount = Entity()
            mount.position = [x, y, side * (width / 2 + depth / 2 - 0.0008)]

            let horizontal = ModelEntity(
                mesh: .generateBox(width: armLength, height: armThickness, depth: depth),
                materials: [cross]
            )
            mount.addChild(horizontal)

            let vertical = ModelEntity(
                mesh: .generateBox(width: armThickness, height: armLength, depth: depth),
                materials: [cross]
            )
            mount.addChild(vertical)

            root.addChild(mount)
        }
    }

    /// 앞머리 지붕 위 경광등. 색 한 덩어리는 그냥 지붕에 얹은 혹으로 보인다 —
    /// 차 폭을 가로질러 좌·중앙·우 세 토막으로 나눠야 진짜 라이트바처럼 읽힌다.
    /// 가운데는 양옆을 가르는 얇은 경계선 정도라 좌우 두 덩이보다 훨씬 좁다.
    ///
    /// 소방차·경찰차는 실제 사이렌 배색(빨강+흰색+빨강, 빨강+흰색+파랑)을 그대로 쓴다 —
    /// 구급차만 초록·아이보리 조합을 쓴다(`colors` 기본값).
    private static func addSiren(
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

    // MARK: - 캐빈 (유리창 띠 + 지붕)

    /// 차체 위에 유리창 띠를 두르고 그 위에 지붕을 얹는다.
    ///
    /// **지붕을 유리보다 한참 작게 만드는 게 요점이다.** 카메라가 위에서 내려다보기 때문에
    /// 지붕 윗면이 화면에서 가장 큰 면이 된다 — 지붕이 크면 유리가 옆구리에 두른 갈색 테두리로만
    /// 보이고 차는 색칠한 상자가 된다. 지붕을 줄여야 위에서 봤을 때 창문이 사방으로 둘러 보인다.
    ///
    /// 유리는 차체보다 좁다. 실제 차도 유리 부분이 차체 폭 안으로 들어가 있다.
    ///
    /// 지붕 윗면 높이를 돌려준다 — 경광등이 그 위에 올라앉아야 한다.
    @discardableResult
    private static func addCabin(
        to root: Entity,
        baseY: Float,
        length: Float,
        width: Float,
        offsetX: Float,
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
        glass.position = [offsetX, baseY + glassHeight / 2, 0]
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
        roof.position = [offsetX, baseY + glassHeight + roofHeight / 2, 0]
        root.addChild(roof)

        return baseY + glassHeight + roofHeight
    }

    // MARK: - 헤드라이트

    /// 앞 끝에 박힌 작은 흰 두 점. 이것만으로 앞뒤가 정해진다.
    /// 무대가 흰색이어도 헤드라이트는 차체(원색) 위에 박히므로 그대로 읽힌다.
    ///
    /// 앞면과 딱 맞추면 화면에서 1픽셀이라 안 보인다 — 살짝 튀어나오게 둬야 읽힌다.
    /// 칸 사이에 틈(`vehicleInset`)이 있어서 이만큼은 삐져나와도 옆 칸을 안 넘는다.
    ///
    /// **흰 차(경찰차)에서는 `onWhite`를 켜라.** 흰 몸통에 흰 램프를 박으면 통째로 사라진다.
    private static func addHeadlights(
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
    private static func addWheels(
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
