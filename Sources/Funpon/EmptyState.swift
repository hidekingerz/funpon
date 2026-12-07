import SwiftUI

/// 一覧に何もないときに、一覧の場所に出す表示。アイコンと 1 文を中央に置く。
///
/// 文言は場面で書き分ける（design-system.md の「空の状態」）。
/// - 初めて使うときの空: 何をすれば項目が並ぶかを書く（例: 「⌘N でスニペットを追加します」）。
/// - 検索で見つからないときの空: 「一致する項目はありません」。アイコンは出さない。
public struct EmptyState: View {
    @Environment(\.funponTextScale) private var scale
    private let symbolName: String?
    private let message: String

    /// - Parameters:
    ///   - symbolName: タブのアイコンと同じ SF Symbol。検索で見つからないときは nil。
    ///   - message: 1〜2 文。1 文なら文末に「。」を付けず、2 文ならすべての文に付ける。
    public init(symbolName: String? = nil, message: String) {
        self.symbolName = symbolName
        self.message = message
    }

    public var body: some View {
        VStack(spacing: Metrics.EmptyState.spacing) {
            if let symbolName {
                Image(systemName: symbolName)
                    .font(.system(size: Metrics.EmptyState.iconSize * scale))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            Text(message)
                .font(.system(size: Metrics.EmptyState.textSize * scale))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, Metrics.EmptyState.horizontalPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// 検索で見つからないときの空。文言は両アプリで同じにする。
    public static var noMatches: EmptyState {
        EmptyState(message: "一致する項目はありません")
    }
}
