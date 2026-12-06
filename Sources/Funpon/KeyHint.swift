import SwiftUI

/// キーをチップで、意味を secondary の文字で並べるヒント。パネルのフッターに左から並べる。
/// 文言の大きさは周りの `.font` を受け継ぎ、キーのチップだけ `funponTextScale` で決める。
public struct KeyHint: View {
    @Environment(\.funponTextScale) private var scale
    private let key: String
    private let label: String

    public init(key: String, label: String) {
        self.key = key
        self.label = label
    }

    public var body: some View {
        HStack(spacing: Metrics.KeyHint.spacing) {
            Text(key)
                .font(.system(size: Metrics.KeyHint.fontSize * scale, weight: .medium, design: .rounded))
                .padding(.horizontal, Metrics.KeyHint.horizontalPadding)
                .padding(.vertical, Metrics.KeyHint.verticalPadding)
                .background(RoundedRectangle(cornerRadius: Metrics.KeyHint.cornerRadius).fill(.quaternary))
            Text(label)
                .foregroundStyle(.secondary)
        }
    }
}
