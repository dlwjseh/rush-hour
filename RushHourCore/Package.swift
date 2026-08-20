// swift-tools-version: 6.0
import PackageDescription

// 게임 규칙만 담는 순수 Swift 패키지.
// UI·RealityKit 의존성이 하나도 없어야 한다 — 콘솔에서 테스트할 수 있고,
// 나중에 아트 디렉션을 통째로 바꿔도 이 패키지는 그대로 간다.
let package = Package(
    name: "RushHourCore",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "RushHourCore", targets: ["RushHourCore"])
    ],
    targets: [
        .target(name: "RushHourCore"),
        .testTarget(name: "RushHourCoreTests", dependencies: ["RushHourCore"])
    ]
)
