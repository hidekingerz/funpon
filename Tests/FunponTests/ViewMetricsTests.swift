import CoreGraphics
import SwiftUI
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
        #expect(Metrics.Row.hoverFillOpacity == 0.06)
    }

    @Test func 行の地は選択がホバーより強い() {
        let colors = SelectionColors(accent: Color.Resolved(red: 0, green: 122.0 / 255, blue: 1))
        #expect(RowBackground.fill(isSelected: true, isHovered: true, colors: colors) == Color(colors.fill))
        #expect(RowBackground.fill(isSelected: true, isHovered: false, colors: colors) == Color(colors.fill))
        #expect(RowBackground.fill(isSelected: false, isHovered: true, colors: colors) == Color.primary.opacity(0.06))
        #expect(RowBackground.fill(isSelected: false, isHovered: false, colors: colors) == .clear)
    }

    @Test func 空の状態の寸法() {
        #expect(Metrics.EmptyState.iconSize == 28)
        #expect(Metrics.EmptyState.textSize == 13)
        #expect(Metrics.EmptyState.spacing == 6)
        #expect(Metrics.EmptyState.horizontalPadding == 12)
    }
}
