import RealityKit
import RushHourCore

/// 차종별 조형 일곱. `VehicleModel.make`가 종류를 보고 이 중 하나를 부른다.
///
/// **한 파일에 한 관심사다** — 여기는 "무슨 차로 보이나"만 다루고, 조립·집기 판정은
/// `VehicleModel.swift`, 여러 차종이 나눠 쓰는 부품은 `VehicleParts.swift`에 있다.
///
/// 조형 값을 고칠 땐 **반드시 렌더해서 봐라.** 카메라가 위에서 내려다보기 때문에 옆에서
/// 멀쩡한 비율이 위에서는 완전히 다르게 읽힌다 — 여기 적힌 비율들은 전부 그렇게 맞춘 값이다.
@MainActor
extension VehicleModel {

    // MARK: - 승용차

    /// 낮은 차체 + 유리창 띠 + 지붕. 캐빈을 뒤로 밀어 앞쪽에 보닛을 남긴다.
    static func buildCar(on root: Entity, length: Float, width: Float, color: DioramaColor) {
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
    static func buildTruck(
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
    static func buildBus(on root: Entity, length: Float, width: Float, color: DioramaColor) {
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
    static func buildFireTruck(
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
    static func buildPoliceCar(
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

    // MARK: - 포크레인

    /// 무한궤도 위에 얹힌 상부체 + 앞으로 뻗은 붐·암·버킷.
    ///
    /// **포크레인을 갈라 주는 건 바퀴가 없다는 것과 앞으로 뻗은 팔이다.** 판에 있는 다른
    /// 차는 전부 바퀴 넷(또는 여섯)이 옆구리에 붙은 상자인데, 이 차만 옆구리가 통짜
    /// 궤도 두 줄이고 몸통 앞으로 팔이 나와 있다 — 위에서 내려다보면 앞칸 절반이
    /// 몸통이 아니라 팔로 채워져서, 같은 3칸인데도 실루엣이 곧바로 갈린다.
    ///
    /// **팔을 접어 세우지 않고 앞으로 뻗는다.** 실제 포크레인처럼 붐을 몸통 위로 접어
    /// 올리면 위에서 보는 카메라에서는 팔이 몸통에 겹쳐 접혀서 그냥 혹으로 보인다 —
    /// 한 번만 꺾은 산 모양으로 앞으로 뻗어야 팔 길이가 화면에 그대로 나온다.
    ///
    /// **운전실을 한쪽으로 민다.** 가운데 두면 팔이 운전실 위로 지나가 겹치고, 그러면
    /// 위에서 봤을 때 운전실이 사라진다. 실제 포크레인도 운전실이 왼쪽, 붐이 그 옆이다.
    ///
    /// 색은 판별 색을 그대로 쓴다(`VehicleKind.forcedColor`가 nil이다) — 다만
    /// 배치는 `LevelPalette`에서 전부 `mustard`로 잡아 뒀다. 포크레인은 노랑이 관습이라
    /// 그 편이 무슨 기계인지 빨리 읽힌다.
    static func buildExcavator(on root: Entity, length: Float, width: Float, color: DioramaColor) {
        let trackTopY = addTracks(to: root, length: length, width: width, color: color)

        // 상부체. 뒤끝을 차 뒤끝에 맞추면 궤도보다 조금 뒤로 튀어나오는데, 그게 곧
        // 카운터웨이트로 읽힌다 — 따로 덩어리를 붙이지 않아도 뒤가 무거워 보인다.
        //
        // **높이는 트럭·버스에 맞춘다.** 처음에 0.017로 뒀더니 운전실 지붕이 0.045라
        // 트럭(0.053)·버스(0.056)보다 눈에 띄게 낮고 2칸짜리 구급차(0.043)에 가까웠다 —
        // 같은 3칸차 셋이 나란히 서면 포크레인만 작은 차로 보였다. 궤도 위에 얹히느라
        // 바닥부터 낮게 시작하는 데다 팔은 위가 아니라 앞으로 뻗어서 높이를 안 맡기
        // 때문이라, 모자란 몫을 상부체가 다 져야 한다.
        let houseHeight: Float = 0.024
        let houseLength = length * 0.44
        let houseCenterX = -length / 2 + houseLength / 2
        let houseBaseY = trackTopY + 0.001
        let houseTopY = houseBaseY + houseHeight

        // **상부체는 궤도보다 좁다.** 폭을 꽉 채우면 위에서 내려다볼 때 상부체가 궤도를 통째로
        // 덮어서 궤도가 안 보이고, 그러면 바퀴 없는 게 특징인 차인데 바닥이 아예 안 보인다.
        let house = ModelEntity(
            mesh: .generateBox(
                width: houseLength,
                height: houseHeight,
                depth: width * 0.74,
                cornerRadius: 0.005
            ),
            materials: [color.mattePlastic]
        )
        house.position = [houseCenterX, houseBaseY + houseHeight / 2, 0]
        root.addChild(house)

        // 엔진 후드. 트럭 화물칸 윗판과 같은 노릇이다 — 큰 면이 통짜로 남으면 밋밋하다.
        // 운전실 뒤쪽에만 얹어서 앞(운전실)·뒤(엔진)로 상부체가 나뉘어 보이게 한다.
        let hoodLength = houseLength * 0.42
        let hood = ModelEntity(
            mesh: .generateBox(
                width: hoodLength,
                height: 0.003,
                depth: width * 0.62,
                cornerRadius: 0.0015
            ),
            materials: [color.lightened(0.18).mattePlastic]
        )
        hood.position = [houseCenterX - houseLength * 0.26, houseTopY, 0]
        root.addChild(hood)

        // 운전실: 상부체 앞쪽 한쪽 옆. 붐이 반대쪽 옆으로 지나간다.
        addCabin(
            to: root,
            baseY: houseTopY,
            length: houseLength * 0.5,
            width: width * 0.5,
            offsetX: houseCenterX + houseLength * 0.24,
            offsetZ: -width * 0.18,
            glassHeight: 0.010,
            roofHeight: 0.004,
            color: color
        )

        addArm(
            to: root,
            length: length,
            width: width,
            pivot: [houseCenterX + houseLength / 2 - 0.002, houseBaseY + 0.010],
            color: color
        )
    }

    /// 무한궤도 두 줄과 둘을 잇는 하부 프레임. 궤도 윗면 높이를 돌려준다.
    ///
    /// **완전한 검정(`ink`)으로 두지 마라.** 타이어는 작은 점이라 검은 타일에 묻혀도
    /// 되지만, 궤도는 차 옆구리 전체라 여기가 묻히면 상부체가 허공에 뜬 것처럼 보인다.
    /// 검정에서 들어 올려 어두운 회색으로 둔다.
    private static func addTracks(
        to root: Entity,
        length: Float,
        width: Float,
        color: DioramaColor
    ) -> Float {
        let trackHeight: Float = 0.013
        let trackLength = length * 0.62
        let trackDepth = width * 0.24
        // 궤도는 몸통보다 짧고, 앞으로 뻗은 팔을 받치려고 뒤로 치우쳐 있다.
        let trackCenterX = -length * 0.14
        let rubber = Diorama.ink.lightened(0.25).mattePlastic

        for side in [Float(-1), 1] {
            let track = ModelEntity(
                mesh: .generateBox(
                    width: trackLength,
                    height: trackHeight,
                    depth: trackDepth,
                    cornerRadius: trackHeight * 0.45
                ),
                materials: [rubber]
            )
            track.position = [trackCenterX, trackHeight / 2, side * (width / 2 - trackDepth / 2)]
            root.addChild(track)
        }

        // 하부 프레임. 궤도 사이가 비어 있으면 두 줄이 따로 노는 막대로 보인다 —
        // 궤도 윗면 아래에 파묻어서 둘을 하나로 묶는다.
        let frameHeight: Float = 0.005
        let frame = ModelEntity(
            mesh: .generateBox(
                width: trackLength * 0.7,
                height: frameHeight,
                depth: width * 0.55,
                cornerRadius: 0.002
            ),
            materials: [color.darkened(0.3).mattePlastic]
        )
        frame.position = [trackCenterX, trackHeight - frameHeight / 2 - 0.0015, 0]
        root.addChild(frame)

        return trackHeight
    }

    /// 붐 → 암 → 버킷. 두 토막이 얕은 산 모양으로 꺾여 앞으로 뻗는다.
    ///
    /// 토막을 xy 평면에서 눕히는 것이라 **회전축은 z축이다** — 차 길이가 +x이므로
    /// 여기서 각도를 주면 옆에서 본 팔이 꺾인다. y축으로 돌리면 팔이 옆으로 눕는다.
    ///
    /// 버킷은 **밝게** 둔다. 팔 끝에 달린 작은 조각이라 몸통 색으로 칠하면 팔이 그냥
    /// 뭉툭하게 끝난 막대가 되고, 검게 칠하면 검은 타일에 묻혀 사라진다.
    private static func addArm(
        to root: Entity,
        length: Float,
        width: Float,
        pivot: SIMD2<Float>,
        color: DioramaColor
    ) {
        // 팔은 운전실 반대쪽 옆을 지난다(`buildExcavator` 참고).
        //
        // **가늘게 두면 팔이 아니라 안테나로 보인다.** 처음에 몸통 폭의 0.19로 뽑았더니
        // 화면에서 노란 실 한 가닥이 되어 크레인 갈고리처럼 읽혔다 — 이 판에서 제일 가는
        // 부품이 사다리 가로대(0.0028)인데 그것과 비슷했다. 사람 팔뚝만큼 두껍게 둬야 한다.
        let armZ = width * 0.17
        let armDepth = width * 0.30
        let paint = color.mattePlastic

        // **꺾이는 지점은 상부체가 높아진 만큼 같이 올라가야 한다.** 여기를 두고 상부체만
        // 키우면 팔이 몸통 발치에서 나와 그대로 바닥으로 흐르는 막대가 되고, 산 모양이
        // 사라지면서 어디가 붐이고 어디가 암인지 안 보인다. 운전실 지붕(0.052) 바로
        // 아래까지 올려서 팔이 몸통과 같은 키로 읽히게 둔다.
        let knuckle = SIMD2<Float>(length * 0.14, 0.046)
        let tip = SIMD2<Float>(length * 0.41, 0.007)

        func segment(from start: SIMD2<Float>, to end: SIMD2<Float>, thickness: Float) {
            let delta = end - start
            let span = (delta * delta).sum().squareRoot()
            let bar = ModelEntity(
                mesh: .generateBox(
                    width: span,
                    height: thickness,
                    depth: armDepth,
                    cornerRadius: thickness * 0.4
                ),
                materials: [paint]
            )
            let mid = (start + end) / 2
            bar.position = [mid.x, mid.y, armZ]
            bar.orientation = simd_quatf(angle: atan2(delta.y, delta.x), axis: [0, 0, 1])
            root.addChild(bar)
        }

        segment(from: pivot, to: knuckle, thickness: 0.009)
        segment(from: knuckle, to: tip, thickness: 0.0075)

        // 버킷은 팔보다 넓고 낮게, 바닥에 닿게 둔다 — 팔 끝을 그냥 자르면 막대가 되고,
        // 팔과 같은 굵기면 어디까지가 팔이고 어디부터가 버킷인지 안 보인다.
        //
        // **순백에 가깝게 두면 각설탕처럼 보인다.** 팔 끝에 놓인 작고 밝은 정육면체라
        // 그렇다 — 강철 회색까지 눌러서 흰 부품(소방차 사다리)과 갈라 놓고, 앞으로 기울여
        // 땅을 파는 자세를 준다. 팔 끝에 살짝 파묻어야 매달린 게 아니라 이어진 걸로 읽힌다.
        let bucket = ModelEntity(
            mesh: .generateBox(
                width: 0.014,
                height: 0.012,
                depth: width * 0.46,
                cornerRadius: 0.003
            ),
            materials: [Diorama.ink.lightened(0.6).mattePlastic]
        )
        bucket.position = [tip.x + 0.001, 0.006, armZ]
        bucket.orientation = simd_quatf(angle: -0.35, axis: [0, 0, 1])
        root.addChild(bucket)
    }

    // MARK: - 구급차 (목표차 전용)

    /// 승용차보다 각지고 높은, 짧고 뭉툭한 승합차 몸통. 앞머리만 남기고 나머지를 전부
    /// 캐빈으로 채워 트럭·버스와도 승용차와도 다른 실루엣을 만든다 — 목표차는 판마다
    /// 위치가 바뀌어도 이 모양 하나로 곧장 눈에 띄어야 한다.
    static func buildAmbulance(on root: Entity, length: Float, width: Float, color: DioramaColor) {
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
}
