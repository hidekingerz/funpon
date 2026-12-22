import AppKit
import SwiftUI

/// VoiceOver に文言を読み上げさせる。
///
/// パネルの検索欄はフォーカスを持ち続け、HUD は前面に出ない。どちらも、知らせないと読まれない。
/// アプリが前面でなくても届くよう、アプリ全体への読み上げの要求として出す。
@MainActor
enum Announcer {
    static func post(_ text: String, priority: NSAccessibilityPriorityLevel = .medium) {
        guard !text.isEmpty else { return }
        NSAccessibility.post(
            element: NSApplication.shared,
            notification: .announcementRequested,
            userInfo: [.announcement: text, .priority: priority.rawValue]
        )
    }
}

extension View {
    /// 一覧の選択が動いたときに、選んだ行の見出しを VoiceOver で読み上げる。一覧（か、その外側）に付ける。
    ///
    /// フォーカスは検索欄に残るので、↑↓ で選択を動かしても、選んだ行は読まれない。そのため、読み上げを要求する。
    /// 開いた直後の最初の選択は読み上げない（窓と検索欄の読み上げに重ねないため）。
    ///
    /// - Parameter title: 選択中の行の見出し。選択がなければ nil。
    public func funponAnnouncesSelection(_ title: String?) -> some View {
        onChange(of: title) { _, newValue in
            if let newValue {
                Announcer.post(newValue)
            }
        }
    }
}
