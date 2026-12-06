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
        (40, .seconds(2)),
        (41, .milliseconds(2500)),
        (60, .milliseconds(2500)),
        (61, .seconds(3)),
        (80, .seconds(3)),
        (81, .milliseconds(3500)),
        (101, .seconds(4)),
        (1000, .seconds(4)),
    ])
    func 表示時間は文字数で決まる(count: Int, expected: Duration) {
        #expect(HUD.duration(for: String(repeating: "あ", count: count)) == expected)
    }

    @Test func 寸法() {
        #expect(HUD.maxTextWidth == 520)
        #expect(HUD.fadeDuration == 0.3)
        #expect(HUD.Layout.iconSize == 22)
        #expect(HUD.Layout.textSize == 15)
        #expect(HUD.Layout.horizontalPadding == 22)
        #expect(HUD.Layout.verticalPadding == 16)
        #expect(HUD.Layout.cornerRadius == 14)
        #expect(HUD.Layout.spacing == 10)
    }
}
