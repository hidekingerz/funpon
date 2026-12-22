import SwiftUI

/// パネルのフッター。キーのヒントを左に並べ、今の状態の表示と件数を右に出す。
///
/// ヒントの並び順は、確定 → 補助操作 → 編集 → タブ → 閉じる（design-system.md の「フッター」）。
/// そのタブで使えない操作のヒントは渡さない。
public struct Footer<Hints: View>: View {
    private let count: Int?
    private let status: String?
    private let hints: Hints

    /// - Parameters:
    ///   - count: 一覧の件数。0 件でも「0 件」と出す。一覧がない画面（フォーム）では nil にして、件数を出さない。
    ///   - status: 件数の前に置く、今の状態の表示（既定と違う並び順の名前など）。なければ nil。
    ///   - hints: `KeyHint` を並べる。
    public init(count: Int?, status: String? = nil, @ViewBuilder hints: () -> Hints) {
        self.count = count
        self.status = status
        self.hints = hints()
    }

    public var body: some View {
        HStack(spacing: Metrics.Footer.spacing) {
            hints
            Spacer(minLength: Metrics.Footer.spacing)
            if let status {
                Text(status)
                    .foregroundStyle(.secondary)
            }
            if let count {
                Text(Self.countText(count))
                    .foregroundStyle(.secondary)
            }
        }
        .funponFont(.footer)
        .padding(.horizontal, Metrics.Footer.horizontalPadding)
        .padding(.vertical, Metrics.Footer.verticalPadding)
    }

    /// 件数の表示。
    static func countText(_ count: Int) -> String {
        "\(count) 件"
    }
}
