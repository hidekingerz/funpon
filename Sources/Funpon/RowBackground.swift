import SwiftUI

extension View {
    /// 一覧の行の余白と背景と文字色。選択中はアクセント色を暗くした色で塗り、マウスが載った行は薄く塗る。
    ///
    /// 選択中は、中身の文字色も決める（白か黒で、地との比は 4.5:1 以上）。
    /// 見出しは色を指定せずに書く。補足は `.foregroundStyle(.funponSecondary)` で書く。
    /// 中身で `Color.white` などの色を直接指定しない。`.secondary` も使わない（選択中に薄くなり、比が足りなくなる）。
    ///
    /// VoiceOver には、行を 1 つのボタンとして伝える（中身の文字をまとめて読む）。選択中の行には、選択中の属性を付ける。
    /// 読み方を変えたいときは、この修飾子のあとに `.accessibilityElement(children: .ignore)` と `.accessibilityLabel` を付ける。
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
    @Environment(\.self) private var environment

    func body(content: Content) -> some View {
        let colors = SelectionColors(environment: environment)
        content
            .foregroundStyle(Self.text(isSelected: isSelected, colors: colors))
            .environment(\.funponSelection, isSelected ? colors : nil)
            .padding(.horizontal, Metrics.Row.horizontalPadding)
            .padding(.vertical, Metrics.Row.verticalPadding)
            .background(
                RoundedRectangle(cornerRadius: Metrics.Row.cornerRadius)
                    .fill(Self.fill(isSelected: isSelected, isHovered: isHovered || showsHover, colors: colors))
            )
            .onHover { isHovered = $0 }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(Self.accessibilityTraits(isSelected: isSelected))
    }

    /// 行はボタンとして伝える。選択中の行には、選択中の属性を足す。
    static func accessibilityTraits(isSelected: Bool) -> AccessibilityTraits {
        isSelected ? [.isButton, .isSelected] : .isButton
    }

    /// 選択はホバーより強い。
    static func fill(isSelected: Bool, isHovered: Bool, colors: SelectionColors) -> Color {
        if isSelected { return Color(colors.fill) }
        if isHovered { return Color.primary.opacity(Metrics.Row.hoverFillOpacity) }
        return .clear
    }

    /// 中身の文字色。選択中は `SelectionColors` の色にする。選択中でなければ、周りの色のまま。
    static func text(isSelected: Bool, colors: SelectionColors) -> AnyShapeStyle {
        isSelected ? AnyShapeStyle(Color(colors.text)) : AnyShapeStyle(.primary)
    }
}

/// 一覧の行の補足（2 行目、時刻、件数など）の文字色。
///
/// 通常の行では `.secondary` と同じ。選択中の行では、地との比が 4.5:1 以上になる色にする。
/// `Text` に `.secondary` を付けると、選択中は見出しの色を薄めた色になり、比が足りなくなる。
public struct RowSecondaryStyle: ShapeStyle {
    public init() {}

    public func resolve(in environment: EnvironmentValues) -> some ShapeStyle {
        if let selection = environment.funponSelection {
            AnyShapeStyle(Color(selection.secondaryText))
        } else {
            AnyShapeStyle(.secondary)
        }
    }
}

extension ShapeStyle where Self == RowSecondaryStyle {
    /// 一覧の行の補足の文字色。`funponRowBackground(isSelected:)` の中で使う。
    public static var funponSecondary: RowSecondaryStyle { RowSecondaryStyle() }
}

extension EnvironmentValues {
    /// 選択中の行の中身に流す色。選択中でなければ nil。
    @Entry var funponSelection: SelectionColors?
}
