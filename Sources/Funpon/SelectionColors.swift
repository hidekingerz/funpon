import SwiftUI

/// 選択中の行やタブの、地と文字の色。アクセント色から決める。
///
/// - 地: アクセント色を黒で 18% 暗くした色（macOS の一覧の選択も、アクセント色より暗い）。
/// - 文字: 白。白と地の比が 4.5:1 に届かないアクセント色（黄、橙、緑など）では、白と黒のうち比が高いほう。
///   白と黒のどちらかは必ず 4.58:1 以上になるので、どのアクセント色でも 4.5:1 を下回らない。
struct SelectionColors: Equatable {
    /// 選択中の地。
    let fill: Color.Resolved
    /// 選択中の文字（見出し）。白か黒。
    let text: Color.Resolved

    /// アクセント色を暗くする割合。
    static let darkening: Float = 0.18
    /// 文字と地に求める比（WCAG 2.2 の 1.4.3）。
    static let minimumContrast: Double = 4.5
    /// 選択行の上のチップの地に重ねる、文字と反対の色の濃さ。
    static let chipOpacity = Float(Metrics.KeyChip.selectedFillOpacity)

    static let white = Color.Resolved(red: 1, green: 1, blue: 1)
    static let black = Color.Resolved(red: 0, green: 0, blue: 0)

    init(accent: Color.Resolved) {
        let keep = 1 - Self.darkening
        let fill = Color.Resolved(red: accent.red * keep, green: accent.green * keep, blue: accent.blue * keep)
        let onWhite = Self.contrast(Self.white, fill)
        let usesWhite = onWhite >= Self.minimumContrast || onWhite >= Self.contrast(Self.black, fill)
        self.fill = fill
        self.text = usesWhite ? Self.white : Self.black
    }

    /// environment のアクセント色から決める。
    init(environment: EnvironmentValues) {
        self.init(accent: (environment.funponAccent ?? .accentColor).resolve(in: environment))
    }

    /// 選択中の補足の文字。見出しと同じ色にする（薄くすると、白で 4.5:1 ぎりぎりのアクセント色で下回る）。
    /// 見出しとの差は、大きさと太さで付ける。
    var secondaryText: Color.Resolved { text }

    /// 選択行の上のチップの地。文字と反対の色を重ねて、文字との比を上げる。
    var chipFill: Color.Resolved {
        let other = text == Self.white ? Self.black : Self.white
        return Self.blend(other, over: fill, opacity: Self.chipOpacity)
    }

    /// top を opacity の濃さで bottom に重ねた色。
    static func blend(_ top: Color.Resolved, over bottom: Color.Resolved, opacity: Float) -> Color.Resolved {
        Color.Resolved(
            red: top.red * opacity + bottom.red * (1 - opacity),
            green: top.green * opacity + bottom.green * (1 - opacity),
            blue: top.blue * opacity + bottom.blue * (1 - opacity)
        )
    }

    /// WCAG の相対輝度。
    static func luminance(_ color: Color.Resolved) -> Double {
        0.2126 * Double(color.linearRed) + 0.7152 * Double(color.linearGreen) + 0.0722 * Double(color.linearBlue)
    }

    /// WCAG のコントラスト比（1〜21）。
    static func contrast(_ a: Color.Resolved, _ b: Color.Resolved) -> Double {
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }
}

extension EnvironmentValues {
    /// アクセント色の代わりに使う色。スナップショットで、テストを動かす Mac の設定に左右されない色を渡すのに使う。
    /// nil なら `Color.accentColor`（システムの設定か、アプリの AccentColor）。
    @Entry var funponAccent: Color?
}
