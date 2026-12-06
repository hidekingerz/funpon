import SwiftUI

extension View {
    /// 一覧の行の余白と背景。選択中はアクセント色で塗り、マウスが載った行は薄く塗る。
    ///
    /// 窓が前面でないときの選択の色（unemphasized）は持たない。パネルはキーを失うと閉じるため（design-system.md）。
    public func funponRowBackground(isSelected: Bool) -> some View {
        modifier(RowBackground(isSelected: isSelected))
    }
}

struct RowBackground: ViewModifier {
    let isSelected: Bool
    /// 見本とスナップショットで、マウスが載った見た目を出すため。
    var showsHover = false
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, Metrics.Row.horizontalPadding)
            .padding(.vertical, Metrics.Row.verticalPadding)
            .background(
                RoundedRectangle(cornerRadius: Metrics.Row.cornerRadius)
                    .fill(Self.fill(isSelected: isSelected, isHovered: isHovered || showsHover))
            )
            .onHover { isHovered = $0 }
    }

    /// 選択はホバーより強い。
    static func fill(isSelected: Bool, isHovered: Bool) -> Color {
        if isSelected { return .accentColor }
        if isHovered { return Color.primary.opacity(Metrics.Row.hoverFillOpacity) }
        return .clear
    }
}
