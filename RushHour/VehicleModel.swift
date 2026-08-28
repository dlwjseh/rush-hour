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
///
/// **파일 셋이 한 타입을 나눠 맡는다.** 차종이 여섯으로 늘면서 한 파일이 800줄 가까이 됐는데,
/// 실제로는 성질이 다른 셋이 섞여 있었다 — 조형을 손보러 들어와서 집기 판정을 스쳐 지나가야 했다.
///
/// - `VehicleModel.swift`(여기) — 조립·이름·색·집기. **차종을 하나도 모른다**, 종류를 보고 넘길 뿐이다.
/// - `VehicleShapes.swift` — 차종별 조형 일곱(승용차·트럭·버스·소방차·경찰차·포크레인·구급차).
/// - `VehicleParts.swift` — 여러 차종이 나눠 쓰는 부품(캐빈·경광등·헤드라이트·바퀴)과 공통 치수.
///
/// 나뉜 쪽 멤버들이 `private`이 아닌 건 **파일이 갈렸기 때문이지 밖에 열어 준 게 아니다** —
/// 앱 타겟 안에서만 보이고, 부르는 곳은 여전히 이 셋뿐이다.
/// 차체 실루엣 종류. 색과 마찬가지로 판마다 손으로 지정한다(`LevelPalette.kind(of:in:)`).
///
/// `police`·`fire`는 **색을 스스로 정한다**(`forcedColor`) — 나머지는 `LevelPalette`가 준
/// 판별 색을 그대로 쓴다. 경찰차가 초록이거나 소방차가 보라면 무슨 차인지 알 수 없어서다.
enum VehicleKind {
    case car, truck, bus
    case police, fire
    case excavator

    /// 종류가 색까지 정하는 차라면 그 색. 아니면 nil — 판별 색을 쓴다.
    ///
    /// **포크레인은 여기 없다.** 노랑이 관습이지만 궤도와 앞으로 뻗은 팔만으로 이미
    /// 갈리므로, 색까지 묶을 이유가 없다 — 대신 `LevelPalette`에서 배치마다 `mustard`로
    /// 잡아 뒀다. 색을 여기서 고정하면 판 그림(`BoardThumbnail`)은 여전히 판별 색을
    /// 쓰기 때문에 카드와 3D가 서로 다른 색이 된다(경찰차·소방차가 이미 그렇다).
    var forcedColor: DioramaColor? {
        switch self {
        case .car, .truck, .bus, .excavator: nil
        case .police:                        Diorama.paper
        case .fire:                          Diorama.cherry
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
        // 실루엣이 달라야 길이를 눈으로 세지 않는다. 2칸은 승용차 아니면 경찰차, 3칸은
        // 트럭·버스·소방차·포크레인이다(`LevelPalette.kind(of:in:)`가 판마다 정한다).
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
            case .excavator:
                buildExcavator(on: chassis, length: length, width: width, color: paint)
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
}
