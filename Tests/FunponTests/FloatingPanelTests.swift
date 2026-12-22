import AppKit
import Testing
@testable import Funpon

@MainActor
struct FloatingPanelTests {
    @Test func 使えない信号ボタンは隠す() {
        for activates in [false, true] {
            let panel = FloatingPanel(contentSize: CGSize(width: 520, height: 420), activates: activates)
            #expect(panel.standardWindowButton(.miniaturizeButton)?.isHidden == true)
            #expect(panel.standardWindowButton(.zoomButton)?.isHidden == true)
            // 閉じるボタンは、マウスで閉じる手段として残す。
            #expect(panel.standardWindowButton(.closeButton)?.isHidden == false)
        }
    }

    @Test func 大の大きさは基準の1点2倍() {
        #expect(FloatingPanel.size(base: CGSize(width: 560, height: 440), scale: 1.2) == CGSize(width: 672, height: 528))
    }

    @Test func 標準の大きさは基準のまま() {
        let base = CGSize(width: 520, height: 420)
        #expect(FloatingPanel.size(base: base, scale: 1.0) == base)
    }

    @Test func 主画面では中央より1割上() {
        let origin = FloatingPanel.origin(for: CGSize(width: 560, height: 440), in: CGRect(x: 0, y: 0, width: 1000, height: 800))
        #expect(origin == CGPoint(x: 220, y: 260))
    }

    @Test func 左にある副画面でもその画面の中に出る() {
        let visible = CGRect(x: -1440, y: 100, width: 1440, height: 900)
        let size = CGSize(width: 560, height: 440)
        let origin = FloatingPanel.origin(for: size, in: visible)
        #expect(origin == CGPoint(x: -1000, y: 420))
        #expect(visible.contains(CGRect(origin: origin, size: size)))
    }

    @Test func 前面に出さないパネルは非アクティブ化パネル() {
        let panel = FloatingPanel(contentSize: CGSize(width: 520, height: 420), activates: false)
        #expect(panel.styleMask == [.titled, .fullSizeContentView, .closable, .nonactivatingPanel])
    }

    @Test func 前面に出すパネルは非アクティブ化しない() {
        let panel = FloatingPanel(contentSize: CGSize(width: 560, height: 440), activates: true)
        #expect(panel.styleMask == [.titled, .fullSizeContentView, .closable])
    }

    @Test(arguments: [false, true])
    func 窓の設定は共通(activates: Bool) {
        let panel = FloatingPanel(contentSize: CGSize(width: 520, height: 420), activates: activates)
        #expect(panel.titleVisibility == .hidden)
        #expect(panel.titlebarAppearsTransparent)
        #expect(panel.isMovableByWindowBackground)
        #expect(panel.level == .floating)
        #expect(panel.collectionBehavior == [.canJoinAllSpaces, .fullScreenAuxiliary, .transient])
        #expect(!panel.hidesOnDeactivate)
        #expect(!panel.isReleasedWhenClosed)
        #expect(panel.canBecomeKey)
        #expect(!panel.canBecomeMain)
    }
}
