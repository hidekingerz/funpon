import SwiftUI

/// パネルの中に出すエラー。一覧の上や、フォームのボタンの上に置く。
///
/// 色だけで示さない（アイコンを付け、文言は primary で出す）。出たときと文言が変わったときに、VoiceOver で読み上げる。
/// どの失敗をパネルの中に出し、どれを HUD に出すかは、design-system.md の「失敗の知らせ方」に従う。
public struct PanelError: View {
    private let message: String

    /// - Parameter message: 何が起きたかと、利用者がすれば直るときは次にすること（「文言」の「失敗の文言」）。
    public init(message: String) {
        self.message = message
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Metrics.PanelError.spacing) {
            Image(systemName: Self.symbolName)
                .foregroundStyle(.red)
                .accessibilityHidden(true)
            Text(message)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .funponFont(.footer)
        .padding(.horizontal, Metrics.PanelError.horizontalPadding)
        .padding(.vertical, Metrics.PanelError.verticalPadding)
        .background(Color.red.opacity(Metrics.PanelError.fillOpacity))
        .task(id: message) {
            AccessibilityNotification.Announcement(message).post()
        }
    }

    static let symbolName = "exclamationmark.triangle.fill"
}
