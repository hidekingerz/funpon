import SwiftUI

/// パネルの中の文字の役割。大きさを決める（× 文字サイズの倍率）。design-system.md の「フォントの目安」と同じ値。
public enum TextRole: CaseIterable, Sendable {
    /// 行の見出し。
    case rowTitle
    /// 行の補足（2 行目、時刻、件数など）。
    case rowDetail
    /// フッター。
    case footer
    /// タブの見出し。
    case tab
    /// 検索欄。
    case search

    /// 倍率を掛ける前の大きさ。
    public var size: CGFloat {
        switch self {
        case .rowTitle: 13
        case .rowDetail, .footer: 11
        case .tab: 12
        case .search: 16
        }
    }
}

extension View {
    /// 役割の大きさに `funponTextScale` を掛けたフォントにする。
    public func funponFont(
        _ role: TextRole, weight: Font.Weight = .regular, design: Font.Design = .default
    ) -> some View {
        modifier(RoleFont(role: role, weight: weight, design: design))
    }
}

private struct RoleFont: ViewModifier {
    @Environment(\.funponTextScale) private var scale
    let role: TextRole
    let weight: Font.Weight
    let design: Font.Design

    func body(content: Content) -> some View {
        content.font(.system(size: role.size * scale, weight: weight, design: design))
    }
}
