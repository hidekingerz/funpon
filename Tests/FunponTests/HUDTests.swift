import AppKit
import CoreGraphics
import Testing
@testable import Funpon

struct HUDTests {
    @Test func 可視領域の下から2割() {
        let origin = HUD.origin(for: CGSize(width: 300, height: 60), in: CGRect(x: 0, y: 0, width: 1000, height: 800))
        #expect(origin == CGPoint(x: 350, y: 160))
    }

    @Test func 副画面でもその画面の中に出る() {
        let visible = CGRect(x: -1440, y: 100, width: 1440, height: 900)
        let size = CGSize(width: 300, height: 60)
        let origin = HUD.origin(for: size, in: visible)
        #expect(origin == CGPoint(x: -870, y: 280))
        #expect(visible.contains(CGRect(origin: origin, size: size)))
    }

    @Test(arguments: [
        (0, Duration.seconds(2)),
        (10, .seconds(2)),
        (11, .milliseconds(2100)),
        (40, .seconds(5)),
        (50, .seconds(6)),
        (70, .seconds(8)),
        (1000, .seconds(8)),
    ])
    func 表示時間は文字数で決まる(count: Int, expected: Duration) {
        #expect(HUD.duration(for: String(repeating: "あ", count: count)) == expected)
        #expect(HUD.duration(for: String(repeating: "あ", count: count), style: .other(symbolName: "trash")) == expected)
    }

    @Test(arguments: [
        (0, Duration.seconds(4)),
        (40, .seconds(7)),
        (60, .seconds(9)),
        (80, .seconds(10)),
        (1000, .seconds(10)),
    ])
    func 失敗と一部だけ成功は2秒長く出す(count: Int, expected: Duration) {
        let text = String(repeating: "あ", count: count)
        #expect(HUD.duration(for: text, style: .failure) == expected)
        #expect(HUD.duration(for: text, style: .partial) == expected)
    }

    @Test(arguments: [
        ("checkmark.circle", HUD.Style.success),
        ("xmark.circle", .failure),
        ("exclamationmark.triangle", .partial),
        ("trash", .other(symbolName: "trash")),
    ])
    func アイコンの名前から重さを決める(symbolName: String, expected: HUD.Style) {
        #expect(HUD.Style(symbolName: symbolName) == expected)
        #expect(expected.symbolName == symbolName)
    }

    @Test func 失敗と一部だけ成功は優先して読み上げる() {
        #expect(HUD.announcementPriority(for: .failure) == .high)
        #expect(HUD.announcementPriority(for: .partial) == .high)
        #expect(HUD.announcementPriority(for: .success) == .medium)
        #expect(HUD.announcementPriority(for: .other(symbolName: "trash")) == .medium)
    }

    @Test func マウスが離れたら残りの時間で消す() {
        #expect(HUD.resumeDelay(remaining: .seconds(3)) == .seconds(3))
        #expect(HUD.resumeDelay(remaining: .milliseconds(200)) == .seconds(1))
        #expect(HUD.resumeDelay(remaining: .zero) == .seconds(1))
    }

    @Test func 表示の札はいま出ている表示だけを指す() {
        var presentations = HUD.Presentations()
        let first = presentations.begin()
        #expect(presentations.isCurrent(first))

        // 続けて出すと、前の表示の札は今の表示を指さない。
        let second = presentations.begin()
        #expect(first != second)
        #expect(!presentations.isCurrent(first))
        #expect(presentations.isCurrent(second))

        // 消えたあとは、どの札も今の表示を指さない。
        presentations.end()
        #expect(!presentations.isCurrent(second))
    }

    @Test func 幅の上限は文言の幅に倍率を掛ける() {
        #expect(HUD.maxWidth(scale: 1.0) == 564)
        #expect(HUD.maxWidth(scale: 1.4) == 772)
    }

    @Test func 寸法() {
        #expect(HUD.maxTextWidth == 520)
        #expect(HUD.fadeDuration == 0.3)
        #expect(HUD.minimumResumeDelay == .seconds(1))
        #expect(HUD.persistentTimeout == .seconds(30))
        #expect(HUD.Layout.iconSize == 22)
        #expect(HUD.Layout.textSize == 15)
        #expect(HUD.Layout.horizontalPadding == 22)
        #expect(HUD.Layout.verticalPadding == 16)
        #expect(HUD.Layout.cornerRadius == 14)
        #expect(HUD.Layout.spacing == 10)
    }
}
