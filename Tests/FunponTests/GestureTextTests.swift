import Testing
@testable import Funpon

struct GestureTextTests {
    @Test func 重複を断る文言() {
        #expect(GestureText.duplicate(label: "左半分") == "この動きは「左半分」で使っています。別の動きを選んでください。")
    }

    @Test func 右ボタンの注意書き() {
        #expect(
            GestureText.rightButtonNote(holdDelay: .milliseconds(500))
                == "右クリックメニューは、ボタンを離したときか、0.5 秒押し続けたときに出ます")
    }

    @Test func 途中の表示は動きと当たっているアクションの名前() {
        #expect(GestureText.progress([.down, .right], actionName: "右半分") == "↓→ 右半分")
        #expect(GestureText.progress([.down, .right], actionName: nil) == "↓→")
    }
}
