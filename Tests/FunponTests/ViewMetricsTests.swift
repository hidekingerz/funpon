import CoreGraphics
import Testing
@testable import Funpon

/// design-system.md に書いた寸法と、部品が使う定数が食い違わないことを確かめる。
struct ViewMetricsTests {
    @Test func キーのヒントの寸法() {
        #expect(Metrics.KeyHint.fontSize == 10)
        #expect(Metrics.KeyHint.horizontalPadding == 4)
        #expect(Metrics.KeyHint.verticalPadding == 1)
        #expect(Metrics.KeyHint.cornerRadius == 3)
        #expect(Metrics.KeyHint.spacing == 4)
    }

    @Test func キーのチップの寸法() {
        #expect(Metrics.KeyChip.fontSize == 11)
        #expect(Metrics.KeyChip.horizontalPadding == 6)
        #expect(Metrics.KeyChip.verticalPadding == 2)
        #expect(Metrics.KeyChip.cornerRadius == 4)
        #expect(Metrics.KeyChip.selectedFillOpacity == 0.2)
        #expect(Metrics.KeyChip.fillOpacity == 0.08)
    }

    @Test func 行の背景の寸法() {
        #expect(Metrics.Row.horizontalPadding == 10)
        #expect(Metrics.Row.verticalPadding == 6)
        #expect(Metrics.Row.cornerRadius == 6)
    }
}
