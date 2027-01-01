// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Funpon",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "Funpon", targets: ["Funpon"]),
        // マウスの動きの監視。イベントを預かるので、使うアプリだけが取り込む。
        .library(name: "FunponGesture", targets: ["FunponGesture"]),
    ],
    dependencies: [
        // テストだけで使う。取り込む側のアプリには入らない。
        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing", from: "1.19.7"),
    ],
    targets: [
        .target(name: "Funpon"),
        .target(name: "FunponGesture", dependencies: ["Funpon"]),
        .testTarget(
            name: "FunponTests",
            dependencies: [
                "Funpon",
                "FunponGesture",
                .product(name: "SnapshotTesting", package: "swift-snapshot-testing"),
            ],
            exclude: ["__Snapshots__"]
        ),
    ]
)
