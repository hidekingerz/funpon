import SwiftUI

/// 部品の見本。Xcode のプレビューとスナップショットテストの両方で使う。
/// 見本の文言は両アプリの今の画面から取る。
enum Catalog {
    /// フッターに並ぶキーのヒント（tatami の並び）と、右寄せの件数。
    struct KeyHints: View {
        @Environment(\.funponTextScale) private var scale

        var body: some View {
            Footer(count: 12) {
                KeyHint(key: "⏎", label: "適用")
                KeyHint(key: "⌘D", label: "お気に入り")
                KeyHint(key: "⌘E", label: "編集")
                KeyHint.nextTab("セット")
                KeyHint(key: "esc", label: "閉じる")
            }
            .frame(width: 520 * scale)
        }
    }

    /// フッターに、今の状態の表示（並び順の名前）を出したとき。
    struct FooterWithStatus: View {
        @Environment(\.funponTextScale) private var scale

        var body: some View {
            Footer(count: 0, status: "よく使う順") {
                KeyHint(key: "⏎", label: "貼り付け")
                KeyHint(key: "⇧⏎", label: "コピー")
                KeyHint.nextTab("スニペット")
                KeyHint(key: "esc", label: "閉じる")
            }
            .frame(width: 520 * scale)
        }
    }

    /// フォームのフッター。件数は出さない。
    struct FooterForForm: View {
        @Environment(\.funponTextScale) private var scale

        var body: some View {
            Footer(count: nil) {
                KeyHint(key: "⌘S", label: "保存")
                KeyHint(key: "esc", label: "キャンセル")
            }
            .frame(width: 520 * scale)
        }
    }

    /// タブの切り替え。2 つのタブと 3 つのタブ。
    struct TabSwitchers: View {
        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                TabSwitcher([.init(0, label: "セット"), .init(1, label: "区画")], selection: .constant(1))
                TabSwitcher(
                    [.init(0, label: "履歴"), .init(1, label: "スニペット"), .init(2, label: "アクション")],
                    selection: .constant(0)
                )
            }
        }
    }

    /// ほかのタブの件数の帯。今のタブにも一致があるときと、ないとき。
    struct OtherTabHints: View {
        @Environment(\.funponTextScale) private var scale

        var body: some View {
            VStack(spacing: 8) {
                OtherTabHint(tabLabel: "セット", count: 1, isOnlyMatch: false) {}
                OtherTabHint(tabLabel: "区画", count: 3, isOnlyMatch: true) {}
                OtherTabHint(tabLabel: "アクション", count: 2, isOnlyMatch: false, showsKey: false) {}
            }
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

    /// まとまりの見出しを挟んだ一覧。
    struct SectionedRows: View {
        var body: some View {
            VStack(spacing: 2) {
                SectionHeader("お気に入り")
                Row(title: "左半分", detail: "区画", key: "⌃⌥←", isSelected: true)
                Row(title: "右半分", detail: "区画", key: "⌃⌥→", isSelected: false)
                SectionHeader("すべての区画")
                Row(title: "左 1/3", detail: "区画", key: nil, isSelected: false)
                Row(title: "中央", detail: "区画", key: nil, isSelected: false)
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

    /// パネルの中に出すエラー。1 文と、折り返す 2 文。
    struct PanelErrors: View {
        @Environment(\.funponTextScale) private var scale

        var body: some View {
            VStack(spacing: 8) {
                PanelError(message: "キーワード「sig」は、ほかのスニペットで使っています")
                PanelError(message: "一覧を読み込めませんでした。fuda を再起動してください。続くときは、設定の「履歴」から保存先を確かめてください。")
            }
            .frame(width: 400 * scale)
        }
    }

    /// 権限タブの状態の行。満たしている、満たしていない、今は要らない。
    struct StatusRows: View {
        var body: some View {
            VStack(spacing: 10) {
                StatusRow("アクセシビリティ権限: 許可済み", state: .met)
                StatusRow("アクセシビリティ権限: 未許可", state: .unmet, actionLabel: "システム設定を開く") {}
                StatusRow("「デスクトップ N へ切り替え」のショートカット: 使うセットがないので不要", state: .notNeeded)
            }
            .frame(width: 480)
        }
    }

    /// 設定の行の注意書き（利用者がすることがある）と、補足（知らせるだけ）。
    struct SettingsNotes: View {
        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                SettingsAttention("アプリを選んでください")
                Text("区画もデスクトップも変えないので、この行は何もしません")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 360, alignment: .leading)
        }
    }

    /// HUD の中身。成功、失敗、一部だけ成功、処理中、折り返す長い文言、結果と理由を改行で分けた文言。
    struct HUDs: View {
        @Environment(\.funponTextScale) private var scale

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                HUDContent(icon: .symbol("checkmark.circle"), text: "「作業」を適用しました", scale: scale, onTap: {})
                HUDContent(icon: .symbol("xmark.circle"), text: "対象のウィンドウがありません", scale: scale, onTap: {})
                HUDContent(icon: .symbol("exclamationmark.triangle"), text: "2 つのうち 1 つを配置しました", scale: scale, onTap: {})
                HUDContent(icon: .progress, text: "「作業」を適用中…", scale: scale, onTap: {})
                HUDContent(
                    icon: .symbol("exclamationmark.triangle"),
                    text: "「作業」の 5 つのうち 3 つを配置しました。Safari とメモは起動していないため飛ばしました。",
                    scale: scale,
                    onTap: {}
                )
                .frame(width: HUD.maxWidth(scale: scale))
                HUDContent(
                    icon: .symbol("exclamationmark.triangle"),
                    text: "「連絡」の 3 つのうち 2 つを配置しました\nMicrosoft Teams は起動していません\nデスクトップの移動を飛ばしました",
                    scale: scale,
                    onTap: {}
                )
            }
        }
    }

    /// 動きのチップ。1 画、2 画、4 画。
    struct GestureChips: View {
        var body: some View {
            HStack(spacing: 12) {
                ForEach([[.down], [.down, .right], [.left, .up, .right, .down]] as [[GestureDirection]], id: \.self) {
                    if let gesture = Gesture($0) {
                        GestureChip(gesture)
                    }
                }
            }
        }
    }

    /// 動きの記録欄の表示。空、記録済み、記録中（読む前と、読んだあと）、断った。
    struct GestureRecorderFields: View {
        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                GestureRecorder.Field(.empty)
                if let gesture = Gesture([.down, .right]) {
                    GestureRecorder.Field(.recorded(gesture))
                }
                GestureRecorder.Field(.recording([]))
                GestureRecorder.Field(.recording([.down, .right]))
                GestureRecorder.Field(.rejected(GestureText.duplicate(label: "左半分")))
            }
        }
    }

    /// きっかけを選ぶ欄。右ボタン（下に長押しまでの時間と補足が出る）と ⌃。
    struct GestureTriggerPickers: View {
        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                GestureTriggerPicker(selection: .constant(.rightButton))
                GestureHoldDelayPicker(selection: .constant(GestureHoldDelay.default))
                GestureTriggerPicker(selection: .constant(.control))
            }
            .frame(width: 380, alignment: .leading)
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
                        .funponFont(.rowTitle)
                    Text(detail)
                        .funponFont(.rowDetail)
                        .foregroundStyle(.funponSecondary)
                }
                Spacer()
                if let key {
                    KeyChip(label: key, isSelected: isSelected)
                }
            }
            .modifier(RowBackground(isSelected: isSelected, showsHover: isHovered))
            .frame(width: 360 * scale)
        }
    }
}

#Preview("キーのヒント") { Catalog.KeyHints().padding() }
#Preview("キーのヒント・特大") { Catalog.KeyHints().padding().environment(\.funponTextScale, TextSize.extraLarge.scale) }
#Preview("フッターの状態の表示") { Catalog.FooterWithStatus().padding() }
#Preview("フォームのフッター") { Catalog.FooterForForm().padding() }
#Preview("タブの切り替え") { Catalog.TabSwitchers().padding() }
#Preview("ほかのタブの件数の帯") { Catalog.OtherTabHints().padding() }
#Preview("キーのチップ") { Catalog.KeyChips().padding() }
#Preview("一覧の行") { Catalog.Rows().padding() }
#Preview("一覧の行・特大") { Catalog.Rows().padding().environment(\.funponTextScale, TextSize.extraLarge.scale) }
#Preview("まとまりの見出し") { Catalog.SectionedRows().padding() }
#Preview("空の状態") { Catalog.EmptyStates().padding() }
#Preview("空の状態・特大") { Catalog.EmptyStates().padding().environment(\.funponTextScale, TextSize.extraLarge.scale) }
#Preview("パネルの中のエラー") { Catalog.PanelErrors().padding() }
#Preview("権限タブの状態の行") { Catalog.StatusRows().padding() }
#Preview("設定の注意書きと補足") { Catalog.SettingsNotes().padding() }
#Preview("動きのチップ") { Catalog.GestureChips().padding() }
#Preview("動きの記録欄") { Catalog.GestureRecorderFields().padding() }
#Preview("きっかけを選ぶ欄") { Catalog.GestureTriggerPickers().padding() }
#Preview("HUD") { Catalog.HUDs().padding() }
#Preview("HUD・特大") { Catalog.HUDs().padding().environment(\.funponTextScale, TextSize.extraLarge.scale) }
