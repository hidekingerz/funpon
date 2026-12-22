import SwiftUI

/// 設定の行に出す、利用者がすることがある注意書き（「アプリを選んでください」など）。直す欄の真下に置く。
///
/// 補足（`.caption`、`.secondary`）は小さい灰色の文字で、直さないと効かない入力には気づきにくい。
/// アイコンに色を付け、文言は primary で出す。色だけで示さない。
/// 知らせるだけで、利用者がすることがない文は、補足の書式のままにする（design-system.md の「設定ウインドウのタブ」）。
public struct SettingsAttention: View {
    private let message: String

    /// - Parameter message: 利用者にしてほしいことを、依頼の 1 文で書く（例: 「アプリを選んでください」）。
    public init(_ message: String) {
        self.message = message
    }

    public var body: some View {
        Label {
            Text(message)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: Self.symbolName)
                .symbolRenderingMode(.multicolor)
                .accessibilityHidden(true)
        }
        .font(.callout)
    }

    static let symbolName = "exclamationmark.triangle.fill"
}
