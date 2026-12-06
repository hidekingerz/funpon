import SwiftUI

/// 部品の見本。Xcode のプレビューとスナップショットテストの両方で使う。
/// 見本の文言は両アプリの今の画面から取る。
enum Catalog {
    /// フッターに並ぶキーのヒント（tatami の並び）と、右寄せの件数。
    struct KeyHints: View {
        @Environment(\.funponTextScale) private var scale

        var body: some View {
            HStack(spacing: 14) {
                KeyHint(key: "⏎", label: "適用")
                KeyHint(key: "⌘D", label: "お気に入り")
                KeyHint(key: "⌘E", label: "編集")
                KeyHint(key: "⇥", label: "セット")
                KeyHint(key: "esc", label: "閉じる")
                Spacer(minLength: 24)
                Text("12 件")
                    .foregroundStyle(.secondary)
            }
            .font(.system(size: 11 * scale))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(width: 520 * scale)
        }
    }

    /// 割当キーのチップ。通常と、選択行の上。
    struct KeyChips: View {
        var body: some View {
            HStack(spacing: 12) {
                KeyChip(label: "⌃⌥1", isSelected: false)
                KeyChip(label: "⌃⌥←", isSelected: false)
                HStack(spacing: 12) {
                    KeyChip(label: "⌃⌥1", isSelected: true)
                    KeyChip(label: "⌃⌥←", isSelected: true)
                }
                .funponRowBackground(isSelected: true)
            }
        }
    }

    /// 一覧の行。選択行、マウスが載った行、通常の行を並べる。
    struct Rows: View {
        var body: some View {
            VStack(spacing: 2) {
                Row(title: "作業", detail: "3 つのアプリ", key: "⌃⌥1", isSelected: true)
                Row(title: "左半分", detail: "区画", key: "⌃⌥←", isSelected: false, isHovered: true)
                Row(title: "会議", detail: "2 つのアプリ", key: nil, isSelected: false)
            }
        }
    }

    /// 空の状態。初めて使うときと、検索で見つからないとき。
    struct EmptyStates: View {
        @Environment(\.funponTextScale) private var scale

        var body: some View {
            HStack(spacing: 0) {
                EmptyState(symbolName: "text.quote", message: "⌘N でスニペットを追加します")
                Divider()
                EmptyState.noMatches
            }
            .frame(width: 520 * scale, height: 160 * scale)
        }
    }

    /// HUD の中身。成功、失敗、一部だけ成功、処理中、折り返す長い文言。
    struct HUDs: View {
        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                HUDContent(icon: .symbol("checkmark.circle"), text: "「作業」を適用しました", onTap: {})
                HUDContent(icon: .symbol("xmark.circle"), text: "対象のウィンドウがありません", onTap: {})
                HUDContent(icon: .symbol("exclamationmark.triangle"), text: "2 つのうち 1 つを配置しました", onTap: {})
                HUDContent(icon: .progress, text: "「作業」を適用中…", onTap: {})
                HUDContent(
                    icon: .symbol("exclamationmark.triangle"),
                    text: "「作業」の 5 つのうち 3 つを配置しました。Safari と メモ は起動していないため飛ばしました。",
                    onTap: {}
                )
                .frame(width: HUD.maxTextWidth + HUD.Layout.horizontalPadding * 2)
            }
        }
    }

    private struct Row: View {
        @Environment(\.funponTextScale) private var scale
        let title: String
        let detail: String
        let key: String?
        let isSelected: Bool
        var isHovered = false

        var body: some View {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13 * scale))
                    Text(detail)
                        .font(.system(size: 11 * scale))
                        .foregroundStyle(isSelected ? Color.white.opacity(0.8) : .secondary)
                }
                Spacer()
                if let key {
                    KeyChip(label: key, isSelected: isSelected)
                }
            }
            .foregroundStyle(isSelected ? Color.white : .primary)
            .modifier(RowBackground(isSelected: isSelected, showsHover: isHovered))
            .frame(width: 360 * scale)
        }
    }
}

#Preview("キーのヒント") { Catalog.KeyHints().padding() }
#Preview("キーのヒント・特大") { Catalog.KeyHints().padding().environment(\.funponTextScale, TextSize.extraLarge.scale) }
#Preview("キーのチップ") { Catalog.KeyChips().padding() }
#Preview("一覧の行") { Catalog.Rows().padding() }
#Preview("一覧の行・特大") { Catalog.Rows().padding().environment(\.funponTextScale, TextSize.extraLarge.scale) }
#Preview("空の状態") { Catalog.EmptyStates().padding() }
#Preview("空の状態・特大") { Catalog.EmptyStates().padding().environment(\.funponTextScale, TextSize.extraLarge.scale) }
#Preview("HUD") { Catalog.HUDs().padding() }
