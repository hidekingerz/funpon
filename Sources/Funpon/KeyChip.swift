import SwiftUI

/// 行に出す割当キーの表記を、角丸の地に載せた小さなチップ。
/// 選択行（アクセント色の塗り）の上では、コントラストを保つため白い文字をそのままの濃さで出す。
public struct KeyChip: View {
    @Environment(\.funponTextScale) private var scale
    private let label: String
    private let isSelected: Bool

    public init(label: String, isSelected: Bool) {
        self.label = label
        self.isSelected = isSelected
    }

    public var body: some View {
        Text(label)
            .font(.system(size: Metrics.KeyChip.fontSize * scale, weight: .medium, design: .rounded))
            .foregroundStyle(isSelected ? Color.white : Color.secondary)
            .padding(.horizontal, Metrics.KeyChip.horizontalPadding)
            .padding(.vertical, Metrics.KeyChip.verticalPadding)
            .background(
                RoundedRectangle(cornerRadius: Metrics.KeyChip.cornerRadius)
                    .fill(
                        isSelected
                            ? Color.white.opacity(Metrics.KeyChip.selectedFillOpacity)
                            : Color.primary.opacity(Metrics.KeyChip.fillOpacity)
                    )
            )
            .accessibilityLabel("キー \(label)")
    }
}
