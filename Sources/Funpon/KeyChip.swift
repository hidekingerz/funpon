import SwiftUI

/// 行に出す割当キーの表記を、角丸の地に載せた小さなチップ。
/// 選択行の上では、行の文字と同じ色（白か黒）で出し、地には文字と反対の色を重ねて、文字との比を上げる。
public struct KeyChip: View {
    @Environment(\.funponTextScale) private var scale
    @Environment(\.self) private var environment
    private let label: String
    private let isSelected: Bool

    public init(label: String, isSelected: Bool) {
        self.label = label
        self.isSelected = isSelected
    }

    public var body: some View {
        // 行の外で使われても色が決まるよう、行が流す色がなければアクセント色から決める。
        let colors = environment.funponSelection ?? SelectionColors(environment: environment)
        Text(label)
            .font(.system(size: Metrics.KeyChip.fontSize * scale, weight: .medium, design: .rounded))
            .foregroundStyle(isSelected ? Color(colors.text) : Color.primary)
            .padding(.horizontal, Metrics.KeyChip.horizontalPadding)
            .padding(.vertical, Metrics.KeyChip.verticalPadding)
            .background(
                RoundedRectangle(cornerRadius: Metrics.KeyChip.cornerRadius)
                    .fill(
                        isSelected
                            ? Color(colors.chipFill)
                            : Color.primary.opacity(Metrics.KeyChip.fillOpacity)
                    )
            )
            .accessibilityLabel("キー \(label)")
    }
}
