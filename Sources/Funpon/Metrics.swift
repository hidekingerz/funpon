import CoreGraphics

/// 部品の寸法。design-system.md の値はここと同じにする。倍率（`funponTextScale`）を掛ける前の値。
enum Metrics {
    enum KeyHint {
        static let fontSize: CGFloat = 10
        static let horizontalPadding: CGFloat = 4
        static let verticalPadding: CGFloat = 1
        static let cornerRadius: CGFloat = 3
        /// キーのチップと文言の間。
        static let spacing: CGFloat = 4
    }

    enum KeyChip {
        static let fontSize: CGFloat = 11
        static let horizontalPadding: CGFloat = 6
        static let verticalPadding: CGFloat = 2
        static let cornerRadius: CGFloat = 4
        /// 選択行の上での地に重ねる、文字と反対の色（白い文字なら黒）の濃さ。
        static let selectedFillOpacity: Double = 0.2
        /// 通常の行での地の primary の濃さ。
        static let fillOpacity: Double = 0.08
    }

    enum GestureRecorder {
        static let width: CGFloat = 220
        static let minHeight: CGFloat = 24
        static let horizontalPadding: CGFloat = 8
        static let verticalPadding: CGFloat = 3
        static let cornerRadius: CGFloat = 6
        /// 欄の地の primary の濃さ。
        static let fillOpacity: Double = 0.06
        /// 記録中の枠（アクセント色）の太さ。
        static let recordingBorderWidth: CGFloat = 2
    }

    enum GestureHoldDelayPicker {
        /// 選ぶ欄と、下の補足の間。
        static let spacing: CGFloat = 4
    }

    enum Row {
        static let horizontalPadding: CGFloat = 10
        static let verticalPadding: CGFloat = 6
        static let cornerRadius: CGFloat = 6
        /// マウスが載った行の地の primary の濃さ。
        static let hoverFillOpacity: Double = 0.06
    }

    enum TabSwitcher {
        static let horizontalPadding: CGFloat = 10
        static let verticalPadding: CGFloat = 4
        static let cornerRadius: CGFloat = 5
        /// タブとタブの間。
        static let spacing: CGFloat = 2
        /// タブをまとめる外枠（quaternary の地）の、内側の余白。
        static let containerPadding: CGFloat = 2
        static let containerCornerRadius: CGFloat = 7
    }

    enum Footer {
        /// ヒントとヒントの間。
        static let spacing: CGFloat = 14
        static let horizontalPadding: CGFloat = 12
        static let verticalPadding: CGFloat = 6
    }

    enum OtherTabHint {
        /// 文言とキーのヒントの間。
        static let spacing: CGFloat = 6
        static let horizontalPadding: CGFloat = 12
        static let verticalPadding: CGFloat = 5
        /// 帯の地のアクセント色の濃さ。
        static let fillOpacity: Double = 0.08
        /// 今のタブに一致する項目がないときの、帯の地のアクセント色の濃さ。
        static let onlyMatchFillOpacity: Double = 0.2
    }

    enum SectionHeader {
        /// 前のまとまりとの間。
        static let topPadding: CGFloat = 8
        /// 見出しと、その下の行との間。
        static let bottomPadding: CGFloat = 2
    }

    enum PanelError {
        /// アイコンと文言の間。
        static let spacing: CGFloat = 6
        static let horizontalPadding: CGFloat = 12
        static let verticalPadding: CGFloat = 5
        /// 帯の地の赤の濃さ。
        static let fillOpacity: Double = 0.12
    }

    enum EmptyState {
        static let iconSize: CGFloat = 28
        static let textSize: CGFloat = 13
        static let spacing: CGFloat = 6
        static let horizontalPadding: CGFloat = 12
    }
}
