import RealityKit
import RushHourCore

/// 차가 올라앉는 무대 — 받침과 주차 칸 격자. 출구는 받침을 파낸 자리다.
///
/// 무대는 판이 바뀌어도 그대로라 한 번 만들어 두고 차만 갈아 끼운다.
enum BoardStage {

    /// 받침 + 격자를 담은 엔티티.
    static func make(exitRow: Int) -> Entity {
        let stage = Entity()
        stage.name = "stage"

        stage.addChild(makePlinth(exitRow: exitRow))
        stage.addChild(makeTiles())

        return stage
    }

    // MARK: - 받침

    private static let plinthCorner: Float = 0.006

    /// 두툼한 받침 판. 두께가 있어야 "테이블 위에 놓인 물건"으로 읽힌다.
    ///
    /// **출구 줄에서는 바깥 테두리가 통째로 없다.** 받침 윤곽이 거기서 한 입 베어 물린 것처럼
    /// 끊겨야 뚫린 걸로 읽힌다 — 테두리 위에 뭘 얹는 방식은 전부 실패했다.
    /// 활주로를 칠해도, 바닥 타일을 이어 깔아도 결국 판 위에 붙인 조각으로 보인다.
    ///
    /// 한 덩어리로 못 만드는 건 RealityKit에 빼기(CSG)가 없어서다. 안쪽 판 하나 +
    /// 출구 줄을 비운 바깥 테두리 막대 둘로 나눠 붙인다.
    ///
    /// **막대를 모서리 반지름의 두 배만큼 안으로 밀어 넣는 게 요점이다.** 그 자리에선 안쪽 판의
    /// 윗면이 이미 둥글게 내려가기 시작한 뒤라 두 윗면이 **선으로만 닿고 면으로는 안 겹친다.**
    /// 그냥 맞대면 이음매에 반지름만큼 홈이 파이고, 겹쳐 놓으면 같은 높이 두 면이 z-파이팅으로 지글거린다.
    private static func makePlinth(exitRow: Int) -> Entity {
        let plinth = Entity()
        let half = BoardGeometry.plinthWidth / 2
        // 바깥 테두리가 시작되는 x. 격자가 여기서 끝난다.
        let inner = BoardGeometry.boardWidth / 2
        let y = -BoardGeometry.plinthHeight / 2

        // 안쪽 판: 출구 쪽 테두리만 빼고 다 덮는다.
        let core = ModelEntity(
            mesh: .generateBox(
                width: half + inner,
                height: BoardGeometry.plinthHeight,
                depth: half * 2,
                cornerRadius: plinthCorner
            ),
            materials: [Diorama.walnut.mattePlastic]
        )
        core.position = [(inner - half) / 2, y, 0]
        plinth.addChild(core)

        // 바깥 테두리 막대 둘. 출구 줄(한 칸)만큼 사이를 비워 둔다.
        let near = inner - plinthCorner * 2
        let lane = BoardGeometry.cellSize
        let z = BoardGeometry.center(of: Cell(row: exitRow, col: 0)).z

        for (from, to) in [(-half, z - lane / 2), (z + lane / 2, half)] {
            let rim = ModelEntity(
                mesh: .generateBox(
                    width: half - near,
                    height: BoardGeometry.plinthHeight,
                    depth: to - from,
                    cornerRadius: plinthCorner
                ),
                materials: [Diorama.walnut.mattePlastic]
            )
            rim.position = [(near + half) / 2, y, (from + to) / 2]
            plinth.addChild(rim)
        }

        return plinth
    }

    // MARK: - 주차 칸

    /// 타일 사이 홈이 파고들 깊이. 받침 윗면보다 이만큼 낮은 바닥이 홈의 밑이 된다.
    private static let grooveDepth: Float = 0.0016

    /// 칸마다 타일 하나. **타일 사이 틈으로 나무가 비치면 안 된다** — 나무 격자가 비치면
    /// 판에서 제일 센 것이 격자가 되어 차보다 먼저 눈에 든다. 그래서 격자 밑에 검은 판을
    /// 한 겹 깔고 타일을 그 위에 띄운다. 틈은 나무가 아니라 **검은 홈**이다.
    ///
    /// 그래도 칸은 세어져야 한다. 그 일은 셋이 나눠 맡는다 —
    /// 홈이 타일보다 어둡고, 타일 옆면이 빛을 받아 모서리가 서고, 체크무늬가 얕게 갈라 준다.
    private static func makeTiles() -> Entity {
        let tiles = Entity()
        let size = BoardGeometry.cellSize - 0.003

        // 홈의 밑바닥. 타일보다 낮아서 그늘이 지고, 타일보다 어두워서 검은 선으로 읽힌다.
        let bed = ModelEntity(
            mesh: .generateBox(
                width: BoardGeometry.boardWidth,
                height: BoardGeometry.tileHeight - grooveDepth,
                depth: BoardGeometry.boardWidth,
                cornerRadius: 0.001
            ),
            materials: [Diorama.asphalt.darkened(0.45).mattePlastic]
        )
        bed.position.y = (BoardGeometry.tileHeight - grooveDepth) / 2
        tiles.addChild(bed)

        for row in 0..<Board.size {
            for col in 0..<Board.size {
                let tile = ModelEntity(
                    mesh: .generateBox(
                        width: size,
                        height: BoardGeometry.tileHeight,
                        depth: size,
                        cornerRadius: 0.002
                    ),
                    materials: [tileMaterial(row: row, col: col)]
                )
                var position = BoardGeometry.center(of: Cell(row: row, col: col))
                position.y = BoardGeometry.tileHeight / 2
                tile.position = position
                tiles.addChild(tile)
            }
        }
        return tiles
    }

    /// 체크무늬로 살짝 명암을 준다. 회전시켜도 칸이 세어진다.
    /// 출구로 뚫은 자리도 이 규칙을 그대로 따라야 이어진 바닥으로 보인다.
    ///
    /// **검은 바닥에서는 밝은 쪽으로 민다.** 흰 바닥일 때는 어두운 쪽으로 눌렀는데,
    /// 검정을 더 누르면 아무 일도 안 일어난다 — 이미 바닥이다.
    /// 대비는 얕게 둔다. 세게 주면 바닥 재질이 아니라 그려 넣은 체크무늬로 보인다.
    private static func tileMaterial(row: Int, col: Int) -> PhysicallyBasedMaterial {
        (row + col).isMultiple(of: 2)
            ? Diorama.asphalt.mattePlastic
            : Diorama.asphalt.lightened(0.055).mattePlastic
    }

}
