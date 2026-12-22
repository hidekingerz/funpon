import CoreGraphics
import SwiftUI
import Testing
@testable import Funpon

/// design-system.md に書いた寸法と、部品が使う定数が食い違わないことを確かめる。
@MainActor
struct ViewMetricsTests {
    @Test func キーのヒントの寸法() {
        #expect(Metrics.KeyHint.fontSize == 10)
        #expect(Metrics.KeyHint.horizontalPadding == 4)
        #expect(Metrics.KeyHint.verticalPadding == 1)
        #expect(Metrics.KeyHint.cornerRadius == 3)
        #expect(Metrics.KeyHint.spacing == 4)
    }

    @Test func タブのヒントは行き先の名前にへを付ける() {
        #expect(KeyHint.nextTabLabel("セット") == "セットへ")
        #expect(KeyHint.nextTabLabel("スニペット") == "スニペットへ")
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

    @Test func フォントの目安() {
        #expect(TextRole.rowTitle.size == 13)
        #expect(TextRole.rowDetail.size == 11)
        #expect(TextRole.footer.size == 11)
        #expect(TextRole.tab.size == 12)
        #expect(TextRole.search.size == 16)
    }

    @Test func タブの切り替えの寸法() {
        #expect(Metrics.TabSwitcher.horizontalPadding == 10)
        #expect(Metrics.TabSwitcher.verticalPadding == 4)
        #expect(Metrics.TabSwitcher.cornerRadius == 5)
        #expect(Metrics.TabSwitcher.spacing == 2)
        #expect(Metrics.TabSwitcher.containerPadding == 2)
        #expect(Metrics.TabSwitcher.containerCornerRadius == 7)
    }

    @Test func フッターの寸法と件数() {
        #expect(Metrics.Footer.spacing == 14)
        #expect(Metrics.Footer.horizontalPadding == 12)
        #expect(Metrics.Footer.verticalPadding == 6)
        #expect(Footer<EmptyView>.countText(0) == "0 件")
        #expect(Footer<EmptyView>.countText(12) == "12 件")
        // 一覧がない画面（フォーム）では、件数を渡さない。
        _ = Footer(count: nil) { EmptyView() }
    }

    @Test func ほかのタブの件数の帯の寸法と文言() {
        #expect(Metrics.OtherTabHint.spacing == 6)
        #expect(Metrics.OtherTabHint.horizontalPadding == 12)
        #expect(Metrics.OtherTabHint.verticalPadding == 5)
        #expect(Metrics.OtherTabHint.fillOpacity == 0.08)
        #expect(Metrics.OtherTabHint.onlyMatchFillOpacity == 0.2)
        #expect(OtherTabHint.message(tabLabel: "セット", count: 1, isOnlyMatch: false) == "セットにも 1 件あります")
        #expect(OtherTabHint.message(tabLabel: "区画", count: 3, isOnlyMatch: true) == "区画に 3 件あります")
    }

    @Test func まとまりの見出しの寸法() {
        #expect(Metrics.SectionHeader.topPadding == 8)
        #expect(Metrics.SectionHeader.bottomPadding == 2)
    }

    @Test func パネルの中のエラーの寸法() {
        #expect(Metrics.PanelError.spacing == 6)
        #expect(Metrics.PanelError.horizontalPadding == 12)
        #expect(Metrics.PanelError.verticalPadding == 5)
        #expect(Metrics.PanelError.fillOpacity == 0.12)
        #expect(PanelError.symbolName == "exclamationmark.triangle.fill")
    }

    @Test func 行はボタンで選択中の行には選択中の属性が付く() {
        #expect(RowBackground.accessibilityTraits(isSelected: true) == [.isButton, .isSelected])
        #expect(RowBackground.accessibilityTraits(isSelected: false) == .isButton)
    }

    @Test func 状態の行のアイコンは形で区別できる() {
        #expect(StatusRow.State.met.symbolName == "checkmark.circle.fill")
        #expect(StatusRow.State.unmet.symbolName == "xmark.circle.fill")
        #expect(StatusRow.State.notNeeded.symbolName == "minus.circle")
        #expect(Set(StatusRow.State.allCases.map(\.symbolName)).count == 3)
    }

    @Test func 設定の注意書きのアイコン() {
        #expect(SettingsAttention.symbolName == "exclamationmark.triangle.fill")
    }

    @Test func 空の状態の寸法() {
        #expect(Metrics.EmptyState.iconSize == 28)
        #expect(Metrics.EmptyState.textSize == 13)
        #expect(Metrics.EmptyState.spacing == 6)
        #expect(Metrics.EmptyState.horizontalPadding == 12)
    }
}
