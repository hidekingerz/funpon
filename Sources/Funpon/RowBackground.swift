import SwiftUI

extension View {
    /// 一覧の行の余白と背景。選択中はアクセント色で塗る。
    public func funponRowBackground(isSelected: Bool) -> some View {
        padding(.horizontal, Metrics.Row.horizontalPadding)
            .padding(.vertical, Metrics.Row.verticalPadding)
            .background(
                RoundedRectangle(cornerRadius: Metrics.Row.cornerRadius)
                    .fill(isSelected ? Color.accentColor : .clear)
            )
    }
}
