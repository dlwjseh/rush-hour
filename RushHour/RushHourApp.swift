import SwiftUI

/// iPhone · iPad · Mac 공용 진입점. 타겟 하나로 세 플랫폼을 모두 빌드한다.
@main
struct RushHourApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        #if os(macOS)
        .defaultSize(width: 520, height: 820)
        #endif
    }
}
