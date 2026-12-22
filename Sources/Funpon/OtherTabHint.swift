import SwiftUI

/// 検索中に、ほかのタブにも一致する項目があることを知らせる帯。一覧の上に出す。押すと、そのタブへ切り替える。
///
/// 今のタブに一致する項目がないときは、帯を濃くして、ほかのタブにあることを目立たせる。
public struct OtherTabHint: View {
    @Environment(\.self) private var environment
    private let tabLabel: String
    private let count: Int
    private let isOnlyMatch: Bool
    private let showsKey: Bool
    private let action: () -> Void

    /// - Parameters:
    ///   - tabLabel: 一致する項目があるタブの名前。
    ///   - count: そのタブで一致する件数。
    ///   - isOnlyMatch: 今のタブに一致する項目がないか。
    ///   - showsKey: ⇥ のヒントを出すか。⇥ で移る先がそのタブでないときは false にする。
    ///   - action: そのタブへ切り替える。
    public init(tabLabel: String, count: Int, isOnlyMatch: Bool, showsKey: Bool = true, action: @escaping () -> Void) {
        self.tabLabel = tabLabel
        self.count = count
        self.isOnlyMatch = isOnlyMatch
        self.showsKey = showsKey
        self.action = action
    }

    public var body: some View {
        let accent = environment.funponAccent ?? .accentColor
        Button(action: action) {
            HStack(spacing: Metrics.OtherTabHint.spacing) {
                Text(Self.message(tabLabel: tabLabel, count: count, isOnlyMatch: isOnlyMatch))
                    .foregroundStyle(isOnlyMatch ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                if showsKey {
                    KeyHint(key: "⇥", label: "切り替え")
                }
                Spacer()
            }
            .funponFont(.footer, weight: isOnlyMatch ? .medium : .regular)
            .padding(.horizontal, Metrics.OtherTabHint.horizontalPadding)
            .padding(.vertical, Metrics.OtherTabHint.verticalPadding)
            .background(
                accent.opacity(isOnlyMatch ? Metrics.OtherTabHint.onlyMatchFillOpacity : Metrics.OtherTabHint.fillOpacity)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// 帯の文言。今のタブにも一致があれば「にも」、なければ「に」。
    static func message(tabLabel: String, count: Int, isOnlyMatch: Bool) -> String {
        "\(tabLabel)\(isOnlyMatch ? "に" : "にも") \(count) 件あります"
    }
}
