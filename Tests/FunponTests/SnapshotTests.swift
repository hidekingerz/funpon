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

    @Test(arguments: Appearance.allCases)
    func フッターの状態の表示(appearance: Appearance) {
        snapshot(Catalog.FooterWithStatus(), size: .standard, appearance: appearance)
    }

    @Test(arguments: Appearance.allCases)
    func フォームのフッター(appearance: Appearance) {
        snapshot(Catalog.FooterForForm(), size: .standard, appearance: appearance)
    }

    @Test(arguments: cases)
    func タブの切り替え(size: TextSize, appearance: Appearance) {
        snapshot(Catalog.TabSwitchers(), size: size, appearance: appearance)
    }

    @Test(arguments: cases)
    func ほかのタブの件数の帯(size: TextSize, appearance: Appearance) {
        snapshot(Catalog.OtherTabHints(), size: size, appearance: appearance)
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
    func まとまりの見出し(size: TextSize, appearance: Appearance) {
        snapshot(Catalog.SectionedRows(), size: size, appearance: appearance)
    }

    /// 白い文字では比が足りないアクセント色。文字が黒になる。
    @Test(arguments: Appearance.allCases)
    func 一覧の行_黄のアクセント(appearance: Appearance) {
        snapshot(Catalog.Rows(), size: .standard, appearance: appearance, accent: Self.yellow)
    }

    @Test(arguments: cases)
    func 空の状態(size: TextSize, appearance: Appearance) {
        snapshot(Catalog.EmptyStates(), size: size, appearance: appearance)
    }

    @Test(arguments: cases)
    func パネルの中のエラー(size: TextSize, appearance: Appearance) {
        snapshot(Catalog.PanelErrors(), size: size, appearance: appearance)
    }

    /// 設定ウインドウの中身なので、文字サイズの倍率は掛からない。
    @Test(arguments: Appearance.allCases)
    func 権限タブの状態の行(appearance: Appearance) {
        snapshot(Catalog.StatusRows(), size: .standard, appearance: appearance)
    }

    @Test(arguments: Appearance.allCases)
    func 設定の注意書きと補足(appearance: Appearance) {
        snapshot(Catalog.SettingsNotes(), size: .standard, appearance: appearance)
    }

    @Test(arguments: Appearance.allCases)
    func HUDの中身(appearance: Appearance) {
        snapshot(Catalog.HUDs(), size: .standard, appearance: appearance)
    }

    /// HUD にも文字サイズの倍率を掛ける。標準は上の `HUDの中身` で撮る。
    @Test(arguments: [TextSize.large, .extraLarge])
    func HUDの中身_文字サイズ(size: TextSize) {
        snapshot(Catalog.HUDs(), size: size, appearance: .light)
    }

    @Test(arguments: cases)
    func 動きのチップ(size: TextSize, appearance: Appearance) {
        snapshot(Catalog.GestureChips(), size: size, appearance: appearance)
    }

    /// 設定ウインドウの中身なので、文字サイズの倍率は掛からない。
    @Test(arguments: Appearance.allCases)
    func 動きの記録欄(appearance: Appearance) {
        snapshot(Catalog.GestureRecorderFields(), size: .standard, appearance: appearance)
    }

    @Test(arguments: Appearance.allCases)
    func きっかけを選ぶ欄(appearance: Appearance) {
        snapshot(Catalog.GestureTriggerPickers(), size: .standard, appearance: appearance)
    }

    /// macOS の既定のアクセント色（青）。テストを動かす Mac の設定で画像が変わらないよう、色を決めて撮る。
    static let blue = Color(red: 0, green: 122.0 / 255, blue: 1)
    static let yellow = Color(red: 1, green: 199.0 / 255, blue: 38.0 / 255)

    private func snapshot(
        _ view: some View, size: TextSize, appearance: Appearance, accent: Color = SnapshotTests.blue,
        fileID: StaticString = #fileID, file: StaticString = #filePath,
        testName: String = #function, line: UInt = #line, column: UInt = #column
    ) {
        let hosting = NSHostingView(
            rootView: view
                .environment(\.funponAccent, accent)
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
