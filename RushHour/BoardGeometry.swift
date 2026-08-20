import RealityKit
import RushHourCore

/// 격자 좌표와 3D 좌표를 잇는 **유일한 출처**.
///
/// 보드를 그리는 쪽과 손가락 위치를 칸으로 되돌리는 쪽(5단계 드래그)이 같은 식을 써야 한다.
/// 양쪽에서 따로 계산하면 화면과 규칙이 조용히 어긋난다.
///
/// 축 약속:
/// - `col` → **x**, 0이 왼쪽(−x), 5가 오른쪽(+x). 출구는 +x 쪽 벽에 있다.
/// - `row` → **z**, 0이 뒤(−z), 5가 앞(+z).
/// - 차가 굴러다니는 바닥이 `surfaceY`.
enum BoardGeometry {

    /// 한 칸의 크기. 씬 전체가 이 값에서 파생된다.
    static let cellSize: Float = 0.05

    /// 보드 한 변. 6칸이니 0.30이다.
    static let boardWidth = cellSize * Float(Board.size)

    /// 받침이 보드 밖으로 나온 폭.
    static let plinthMargin: Float = 0.022

    static let plinthWidth = boardWidth + plinthMargin * 2
    static let plinthHeight: Float = 0.016

    /// 바닥 타일 두께. 받침 위에 얹혀서 이만큼 솟는다.
    static let tileHeight: Float = 0.003

    /// 차가 놓이는 높이. 타일 윗면이다.
    static let surfaceY = tileHeight

    /// 차와 칸 경계 사이의 틈. 차가 칸을 꽉 채우면 딱딱해 보인다.
    static let vehicleInset: Float = 0.006

    // MARK: - 칸 → 좌표

    /// 칸 한가운데의 x·z. 보드 한가운데가 원점이다.
    static func center(of cell: Cell) -> SIMD3<Float> {
        SIMD3(
            x: position(along: cell.col),
            y: surfaceY,
            z: position(along: cell.row)
        )
    }

    /// 차가 덮은 칸들의 한가운데.
    static func center(of vehicle: Vehicle) -> SIMD3<Float> {
        let head = center(of: vehicle.head)
        let tail = center(of: vehicle.tail)
        return (head + tail) / 2
    }

    /// 출구 밖으로 빠져나간 차의 자리.
    ///
    /// 격자에 없는 칸이라 `center(of:)`로는 못 구한다 — 받침 밖으로 **완전히** 나가야 해서
    /// 차 길이만큼 더 민다. 꼬리까지 받침을 벗어나야 "나갔다"로 읽히고,
    /// 조금이라도 걸쳐 있으면 판에서 튀어나온 것처럼 보인다.
    static func escapedCenter(of vehicle: Vehicle) -> SIMD3<Float> {
        var position = center(of: vehicle)
        position.x = plinthWidth / 2 + Float(vehicle.length) * cellSize
        return position
    }

    /// 격자 인덱스 하나를 축 좌표로. 0이 왼쪽/뒤 끝, 5가 오른쪽/앞 끝.
    private static func position(along index: Int) -> Float {
        (Float(index) + 0.5) * cellSize - boardWidth / 2
    }

    // MARK: - 좌표 → 칸

    /// 보드 평면 위의 한 점이 어느 칸인지. 보드 밖이면 nil.
    ///
    /// 5단계에서 손가락이 찍은 지점을 칸으로 되돌릴 때 쓴다.
    static func cell(at point: SIMD3<Float>) -> Cell? {
        let col = index(from: point.x)
        let row = index(from: point.z)
        guard (0..<Board.size).contains(col), (0..<Board.size).contains(row) else { return nil }
        return Cell(row: row, col: col)
    }

    private static func index(from position: Float) -> Int {
        Int(((position + boardWidth / 2) / cellSize).rounded(.down))
    }

    // MARK: - 차 크기

    /// 차 한 대가 차지하는 크기. 놓인 방향으로 길고 반대로는 한 칸이다.
    ///
    /// 항상 **+x 방향으로 긴** 크기를 준다. 세로 차는 y축으로 돌려서 세운다 —
    /// 방향마다 따로 만들면 두 벌을 관리하게 된다.
    static func footprint(of vehicle: Vehicle) -> (length: Float, width: Float) {
        (
            length: Float(vehicle.length) * cellSize - vehicleInset,
            width: cellSize - vehicleInset
        )
    }

    /// 세로 차를 세우는 회전. 가로 차는 회전이 없다.
    static func rotation(for orientation: Orientation) -> simd_quatf {
        switch orientation {
        case .horizontal: simd_quatf(angle: 0, axis: [0, 1, 0])
        case .vertical:   simd_quatf(angle: .pi / 2, axis: [0, 1, 0])
        }
    }
}
