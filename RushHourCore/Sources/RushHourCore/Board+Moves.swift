// 보드의 이동 규칙. 규칙 자체는 한 줄로 요약된다 —
// 차는 놓인 방향으로만, 빈 칸으로만, 뛰어넘지 않고 미끄러진다.

extension Board {

    // MARK: - 어디까지 갈 수 있나

    /// 차 하나가 지금 갈 수 있는 거리의 범위. 항상 0을 포함한다.
    ///
    /// 예를 들어 `-1...2`면 뒤로 1칸, 앞으로 2칸까지 갈 수 있다는 뜻이다.
    /// 4단계 드래그에서 손가락을 이 범위 안에 가두는 데 그대로 쓴다.
    public func movementRange(of vehicleID: Int) -> ClosedRange<Int> {
        guard let vehicle = vehicle(id: vehicleID) else { return 0...0 }

        var forward = 0
        while isEmpty(vehicle.head.advanced(by: forward + 1, along: vehicle.orientation)) {
            forward += 1
        }

        var backward = 0
        while isEmpty(vehicle.tail.advanced(by: backward - 1, along: vehicle.orientation)) {
            backward -= 1
        }

        return backward...forward
    }

    /// 둘 수 있는 수인지만 확인한다. 이유가 필요하면 `moved(_:)`를 쓴다.
    public func canPlay(_ move: Move) -> Bool {
        move.steps != 0 && movementRange(of: move.vehicleID).contains(move.steps)
    }

    /// 지금 둘 수 있는 모든 수. 3단계 솔버가 이걸로 가지를 친다.
    ///
    /// 한 칸씩이 아니라 갈 수 있는 거리마다 하나씩 만든다 —
    /// "몇 칸이든 한 번 미는 게 1수"라는 `Move`의 정의를 지키기 위해서다.
    public var legalMoves: [Move] {
        vehicles.flatMap { vehicle in
            movementRange(of: vehicle.id)
                .filter { $0 != 0 }
                .map { Move(vehicleID: vehicle.id, steps: $0) }
        }
    }

    // MARK: - 한 수 두기

    /// 한 수 둔 새 보드. 값 타입이라 원본은 그대로 남는다.
    public func moved(_ move: Move) throws -> Board {
        var next = self
        try next.apply(move)
        return next
    }

    /// 제자리에서 한 수 둔다.
    public mutating func apply(_ move: Move) throws {
        guard let index = vehicles.firstIndex(where: { $0.id == move.vehicleID }) else {
            throw MoveError.noSuchVehicle(id: move.vehicleID)
        }
        guard move.steps != 0 else { throw MoveError.zeroSteps }

        let vehicle = vehicles[index]
        let direction = move.steps > 0 ? 1 : -1
        // 미는 방향의 끝 칸에서 출발한다. 뒤로 밀 때는 꼬리가 앞장선다.
        let edge = move.steps > 0 ? vehicle.head : vehicle.tail

        // 도착 칸만 보면 막힌 차를 뛰어넘어 착지한다. 지나갈 칸을 하나씩 다 본다.
        for step in 1...abs(move.steps) {
            let cell = edge.advanced(by: direction * step, along: vehicle.orientation)
            guard contains(cell) else {
                throw MoveError.offBoard(vehicleID: move.vehicleID, at: cell)
            }
            if let blocker = vehicleID(at: cell) {
                throw MoveError.blocked(vehicleID: move.vehicleID, by: blocker, at: cell)
            }
        }

        relocate(vehicleAt: index, by: move.steps)
    }

    /// 검사 없이 한 수 둔 보드.
    ///
    /// 솔버 전용이다. `legalMoves`가 돌려준 수에만 쓴다 —
    /// 그 수들은 이미 `movementRange`로 갈 수 있음이 증명된 것이라 다시 훑을 이유가 없다.
    /// 탐색은 이 함수를 수십만 번 부른다.
    func movedUnchecked(_ move: Move) -> Board {
        var next = self
        let index = vehicles.firstIndex { $0.id == move.vehicleID }!
        next.relocate(vehicleAt: index, by: move.steps)
        return next
    }

    // MARK: - 탐색용 열쇠

    /// 탐색에서 "이미 와 본 배치"를 알아보는 열쇠.
    ///
    /// 차마다 놓인 방향의 좌표(0~5)만 3비트씩 이어붙인다. 길이·방향·id는 안 담는다 —
    /// 수를 둬도 안 바뀌는 값이라 담을 이유가 없다.
    ///
    /// **같은 보드에서 파생된 배치끼리만 비교할 수 있다.** 차 구성이 다르면 열쇠가 겹칠 수 있다.
    /// 6×6에 최소 길이 2면 차는 많아야 18대라 54비트, `UInt64` 안에 들어간다.
    public var stateKey: UInt64 {
        var key: UInt64 = 0
        for vehicle in vehicles {
            let position = vehicle.orientation == .horizontal ? vehicle.col : vehicle.row
            key = (key << 3) | UInt64(position)
        }
        return key
    }
}
