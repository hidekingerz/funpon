import AppKit
import SnapshotTesting
import SwiftUI
import Testing
@testable import Funpon

/// 部品の見た目を画像で縛る。design-system.md の値を変えたら、ここの画像も更新して PR に差分を載せる。
///
/// 画像は `__Snapshots__/SnapshotTests/` にある。撮り直すときは `SNAPSHOT_TESTING_RECORD=all swift test`。
/// 描画は macOS の版で変わるので、OS を上げたら撮り直す。
@MainActor
struct SnapshotTests {
    enum Appearance: String, CaseIterable, Sendable {
        case light
        case dark

        var name: NSAppearance.Name { self == .light ? .aqua : .darkAqua }
        var colorScheme: ColorScheme { self == .light ? .light : .dark }
    }

    nonisolated static let cases: [(TextSize, Appearance)] = TextSize.allCases.flatMap { size in
        Appearance.allCases.map { (size, $0) }
    }

    @Test(arguments: cases)
    func キーのヒント(size: TextSize, appearance: Appearance) {
        snapshot(Catalog.KeyHints(), size: size, appearance: appearance)
    }

    @Test(arguments: cases)
    func キーのチップ(size: TextSize, appearance: Appearance) {
        snapshot(Catalog.KeyChips(), size: size, appearance: appearance)
    }

    @Test(arguments: cases)
    func 一覧の行(size: TextSize, appearance: Appearance) {
        snapshot(Catalog.Rows(), size: size, appearance: appearance)
    }

    @Test(arguments: cases)
    func 空の状態(size: TextSize, appearance: Appearance) {
        snapshot(Catalog.EmptyStates(), size: size, appearance: appearance)
    }

    @Test(arguments: Appearance.allCases)
    func HUDの中身(appearance: Appearance) {
        snapshot(Catalog.HUDs(), size: .standard, appearance: appearance)
    }

    private func snapshot(
        _ view: some View, size: TextSize, appearance: Appearance,
        fileID: StaticString = #fileID, file: StaticString = #filePath,
        testName: String = #function, line: UInt = #line, column: UInt = #column
    ) {
        let hosting = NSHostingView(
            rootView: view
                .environment(\.funponTextScale, size.scale)
                .environment(\.colorScheme, appearance.colorScheme)
                .padding(16)
                .background(Color(nsColor: .windowBackgroundColor))
        )
        hosting.appearance = NSAppearance(named: appearance.name)
        hosting.frame.size = hosting.fittingSize
        assertSnapshot(
            of: hosting, as: .image(precision: 1, perceptualPrecision: 0.98),
            named: "\(size.rawValue)-\(appearance.rawValue)",
            fileID: fileID, file: file, testName: testName, line: line, column: column
        )
    }
}
