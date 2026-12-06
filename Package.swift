// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Funpon",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "Funpon", targets: ["Funpon"]),
    ],
    targets: [
        .target(name: "Funpon"),
        .testTarget(name: "FunponTests", dependencies: ["Funpon"]),
    ]
)
