import SwiftUI

/// 一覧の中のまとまりの見出し（「お気に入り」「ピン留め」など）。行と行のあいだに置く。
///
/// 選択の対象にしない。↑↓ は見出しを飛ばし、フッターの件数にも数えない。
/// 出すのは、検索欄が空で、まとまりが 2 つ以上あるときだけ（design-system.md の「一覧の行」）。
public struct SectionHeader: View {
    private let title: String

    public init(_ title: String) {
        self.title = title
    }

    public var body: some View {
        Text(title)
            .funponFont(.rowDetail, weight: .semibold)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Metrics.Row.horizontalPadding)
            .padding(.top, Metrics.SectionHeader.topPadding)
            .padding(.bottom, Metrics.SectionHeader.bottomPadding)
            .accessibilityAddTraits(.isHeader)
    }
}
