import Foundation
import Observation

/// 화면고정 체크와 마지막 시점 각도. 판을 넘나들어도, 앱을 다시 켜도 그대로다.
///
/// **화면고정과 마지막 각도는 서로 다른 저장이다.** 하나는 사용자가 직접 켜고 끄는 값이고,
/// 하나는 판을 나갈 때마다 조용히 갱신되는 값이다 — 같은 키에 몰아넣지 않는다.
/// 둘 다 판 하나에 매인 값이 아니라 **판을 넘나들어도 이어지는 전역 값**이다.
@Observable
@MainActor
final class ViewportSettings {

    /// 궤도 회전을 막는다. 켜져 있으면 `BoardScene`의 `orbit` 제스처가 각도를 바꾸지 않는다.
    var locked: Bool {
        didSet { defaults.set(locked, forKey: Self.lockedKey) }
    }

    /// 마지막으로 본 각도. 판을 나갈 때 저장해 두고, 다음에 어느 판을 열든 여기서 이어 본다.
    private(set) var azimuth: Float
    private(set) var elevation: Float

    private let defaults: UserDefaults
    private static let lockedKey = "viewLocked"
    private static let azimuthKey = "viewAzimuth"
    private static let elevationKey = "viewElevation"

    /// 저장된 값이 없을 때(첫 실행)의 기본 각도. `BoardScene`의 원래 초기값과 같다.
    static let defaultAzimuth: Float = 0.55
    static let defaultElevation: Float = 0.88

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        locked = defaults.bool(forKey: Self.lockedKey)
        azimuth = defaults.object(forKey: Self.azimuthKey) != nil
            ? defaults.float(forKey: Self.azimuthKey) : Self.defaultAzimuth
        elevation = defaults.object(forKey: Self.elevationKey) != nil
            ? defaults.float(forKey: Self.elevationKey) : Self.defaultElevation
    }

    func saveAngle(azimuth: Float, elevation: Float) {
        self.azimuth = azimuth
        self.elevation = elevation
        defaults.set(azimuth, forKey: Self.azimuthKey)
        defaults.set(elevation, forKey: Self.elevationKey)
    }
}
