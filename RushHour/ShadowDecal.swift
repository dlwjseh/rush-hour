import RealityKit
import CoreGraphics
import Foundation
import RushHourCore

/// 차 밑에 깔리는 부드러운 그림자.
///
/// RealityKit의 방향광 그림자를 쓰지 않는 이유:
/// 보드가 0.35 크기인데 망원 화각(26°) 때문에 카메라가 2.4쯤 떨어져 있다.
/// 섀도맵은 카메라 기준 `maximumDistance` 범위를 덮으므로, 보드에 배정되는 해상도가
/// 전체의 10분의 1도 안 된다 — 차 그림자는 안 나오고 자기 그림자 줄무늬만 낀다.
/// 값을 2부터 20까지 훑어봤지만 그림자가 사라지거나 줄무늬가 끼거나 둘 중 하나였다.
///
/// 대신 차마다 부드러운 얼룩을 하나씩 깔아 준다. 미니어처 극장이 요구하는
/// "크고 부드러운 그림자"를 정확히 원하는 만큼 만들 수 있고, 세 플랫폼에서 똑같이 나온다.
/// 차끼리 서로 그림자를 드리우지는 않지만, 칸이 나뉘어 있어 눈에 띄지 않는다.
@MainActor
enum ShadowDecal {

    /// 키라이트가 오는 반대쪽. 그림자가 이 방향으로 밀린다.
    /// `BoardScene`의 키라이트 위치 `[-0.35, 0.60, 0.42]`에서 나온 값이다.
    private static let slide = SIMD3<Float>(0.013, 0, -0.015)

    /// 그림자가 차 밖으로 번지는 폭. 이 안에서 흐려진다.
    /// 한 칸이 0.05니까 이 정도면 옆 칸까지 부드럽게 걸친다 — "크고 부드러운" 쪽으로 민 값이다.
    private static let blur: Float = 0.019

    /// 차 엔티티 안에서 얼룩을 되찾을 때 쓰는 이름.
    /// 차를 집으면 얼룩을 넓혀야 해서(`VehicleModel.setGrabbed`) 이름이 필요하다.
    static let name = "shadow"

    /// 차 하나의 그림자. 차와 같은 방향으로 눕고, 빛 반대쪽으로 살짝 밀려 있다.
    static func make(for vehicle: Vehicle) -> Entity {
        let (length, width) = BoardGeometry.footprint(of: vehicle)
        let decal = ModelEntity(
            mesh: .generatePlane(width: length + blur * 2, depth: width + blur * 2),
            materials: [material(length: length, width: width)]
        )
        decal.name = name
        decal.orientation = BoardGeometry.rotation(for: vehicle.orientation)
        // 바닥보다 아주 살짝 위. 같은 높이면 어느 쪽이 앞인지 다퉈서 지글거린다.
        decal.position = slide + [0, 0.0004, 0]
        return decal
    }

    // MARK: - 재질

    /// 그림자 진하기. **검은 바닥에서는 이 얼룩이 거의 안 보인다** — 검정 위에 어두운 색을
    /// 깔아 봐야 더 어두워질 데가 없다. 그래도 지우지 마라. 차가 가장자리 칸에 서면 얼룩이
    /// 나무 테두리로 넘어가는데, 거기서는 그대로 보여서 차가 판 위에 놓인 물건으로 읽힌다.
    /// 검은 칸 위에서 차가 뜨는 건 그림자가 아니라 밝은 차 색과 검정의 대비가 맡는다.
    private static let tint = Diorama.shadow.darkened(0.1)
    private static let strength: Float = 0.5

    /// 알파를 **텍스처 안에** 담는다.
    ///
    /// 회색 마스크를 `blending`의 opacity 텍스처로 넘겨 봤지만 투명해지지 않고
    /// 색을 곱하기만 했다(가장자리가 투명 대신 검게 탔다). 그래서 RGBA로 굽는다.
    private static func material(length: Float, width: Float) -> UnlitMaterial {
        var material = UnlitMaterial()
        material.color = .init(tint: .white, texture: .init(mask(length: length, width: width)))
        material.blending = .transparent(opacity: 1.0)
        // **깊이를 쓰지 않는다.** 얼룩은 번짐까지 포함해 옆 칸을 덮으므로 이웃한 차의 얼룩과 겹치고,
        // 둘은 같은 높이라 완전히 같은 평면에 있다. 깊이를 쓰면 먼저 그려진 쪽이 (투명한 부분까지)
        // 깊이를 채워 버려서 나중 쪽이 사각형 경계를 따라 뭉텅 잘려 나간다.
        // 그리는 순서는 카메라 거리로 정해지므로, 시점을 돌리면 잘리는 쪽이 바뀌어 깜빡인다.
        material.writesDepth = false
        return material
    }

    /// 가운데가 진하고 가장자리로 갈수록 사라지는 마스크.
    ///
    /// 차 길이마다 비율이 달라서(2칸·3칸) 그때그때 굽고 캐시한다.
    /// 정사각 텍스처 하나를 늘려 쓰면 긴 쪽 번짐이 같이 늘어나 흐림이 찌그러진다.
    private static var cache: [Int: TextureResource] = [:]

    private static func mask(length: Float, width: Float) -> TextureResource {
        // 픽셀/월드 비율을 고정해서 어떤 크기든 번짐 폭이 같게 나온다.
        let scale: Float = 900
        let pixelWidth = Int((length + blur * 2) * scale)
        let pixelHeight = Int((width + blur * 2) * scale)

        if let cached = cache[pixelWidth &* 4096 &+ pixelHeight] { return cached }

        let texture = bake(
            pixelWidth: pixelWidth,
            pixelHeight: pixelHeight,
            core: SIMD2(length * scale / 2, width * scale / 2),
            falloff: blur * scale
        )
        cache[pixelWidth &* 4096 &+ pixelHeight] = texture
        return texture
    }

    /// 둥근 사각형 거리장으로 RGBA 이미지를 굽는다. 색은 고정이고 알파만 가장자리로 갈수록 빠진다.
    ///
    /// CoreGraphics의 블러 대신 직접 계산하는 이유는 번짐 폭을 월드 단위로 못 박기 위해서다.
    /// 알파를 곱하지 않은 채로(straight alpha) 넘겨야 해서 `CGContext` 대신 버퍼로 직접 만든다 —
    /// 비트맵 컨텍스트는 미리 곱해진 알파만 받는다.
    private static func bake(
        pixelWidth: Int,
        pixelHeight: Int,
        core: SIMD2<Float>,
        falloff: Float
    ) -> TextureResource {
        let red = UInt8(tint.red * 255)
        let green = UInt8(tint.green * 255)
        let blue = UInt8(tint.blue * 255)

        var bytes = [UInt8](repeating: 0, count: pixelWidth * pixelHeight * 4)
        let center = SIMD2(Float(pixelWidth) / 2, Float(pixelHeight) / 2)
        let radius = min(core.x, core.y) * 0.55
        let inner = core - radius

        for y in 0..<pixelHeight {
            for x in 0..<pixelWidth {
                let point = SIMD2(Float(x) + 0.5, Float(y) + 0.5) - center
                // 둥근 사각형까지의 거리. 안쪽이면 음수.
                let outside = abs(point) - inner
                let clamped = SIMD2(max(outside.x, 0), max(outside.y, 0))
                let corner: Float = (clamped * clamped).sum().squareRoot()
                let inside: Float = min(max(outside.x, outside.y), 0)
                let distance: Float = corner + inside - radius

                let t: Float = min(max(distance / falloff, 0), 1)
                // 부드럽게 떨어뜨린다. 선형으로 두면 가장자리에 테두리가 보인다.
                let alpha: Float = (1 - t * t * (3 - 2 * t)) * strength

                let offset = (y * pixelWidth + x) * 4
                bytes[offset] = red
                bytes[offset + 1] = green
                bytes[offset + 2] = blue
                bytes[offset + 3] = UInt8(alpha * 255)
            }
        }

        let data = Data(bytes)
        let image = CGImage(
            width: pixelWidth,
            height: pixelHeight,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: pixelWidth * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue),
            provider: CGDataProvider(data: data as CFData)!,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )!

        return try! TextureResource(image: image, options: .init(semantic: .color))
    }
}
