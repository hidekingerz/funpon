/// ジェスチャーで使う決まった文言。両アプリで同じものを出す（design-system.md の「文言」）。
public enum GestureText {
    /// 別の行で使っている動きを断る理由。
    public static func duplicate(label: String) -> String {
        "この動きは「\(label)」で使っています。別の動きを選んでください。"
    }

    /// きっかけに右ボタンを選んでいるときの補足。
    public static func rightButtonNote(holdDelay: Duration) -> String {
        "右クリックメニューは、ボタンを離したときか、\(GestureHoldDelay.label(holdDelay))押し続けたときに出ます"
    }

    /// 途中の HUD。actionName があれば「↓→ 右半分」、なければ「↓→」。
    public static func progress(_ directions: [GestureDirection], actionName: String?) -> String {
        let strokes = directions.map(\.symbol).joined()
        guard let actionName else { return strokes }
        return "\(strokes) \(actionName)"
    }
}
