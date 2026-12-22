import SwiftUI

/// 設定の権限タブに並べる、権限や OS の設定の状態の行。アイコン、文言、利用者がすることのボタンを並べる。
///
/// 文言は「項目名: 今の状態」と書く（例: 「アクセシビリティ権限: 許可済み」）。満たすべき条件（「〜がオフ」）を書くと、
/// 今そうなっているとも読める。利用者がすることは、ボタンか、節の補足で足す。
/// アイコンは形でも区別できる（色だけで示さない）。
public struct StatusRow: View {
    public enum State: CaseIterable, Sendable {
        /// 満たしている。
        case met
        /// 満たしていない。利用者がすることがある。
        case unmet
        /// 今は要らない（その機能を使う設定がない など）。
        case notNeeded

        var symbolName: String {
            switch self {
            case .met: "checkmark.circle.fill"
            case .unmet: "xmark.circle.fill"
            case .notNeeded: "minus.circle"
            }
        }

        var color: Color {
            switch self {
            case .met: .green
            case .unmet: .red
            case .notNeeded: .secondary
            }
        }
    }

    private let text: String
    private let state: State
    private let actionLabel: String?
    private let action: () -> Void

    /// 状態だけを出す行。
    public init(_ text: String, state: State) {
        self.text = text
        self.state = state
        actionLabel = nil
        action = {}
    }

    /// 利用者がすることのボタンを右に出す行。満たしていないときに使う。
    ///
    /// - Parameter actionLabel: ボタンの文言。別の窓が開くなら「…」は付けず、行き先を書く（例: 「システム設定を開く」）。
    public init(_ text: String, state: State, actionLabel: String, action: @escaping () -> Void) {
        self.text = text
        self.state = state
        self.actionLabel = actionLabel
        self.action = action
    }

    public var body: some View {
        HStack {
            Image(systemName: state.symbolName)
                .foregroundStyle(state.color)
                .accessibilityHidden(true)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            if let actionLabel {
                Button(actionLabel, action: action)
            }
        }
    }
}
