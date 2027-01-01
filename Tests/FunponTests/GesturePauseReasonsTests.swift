import Testing
@testable import FunponGesture

// #expect は引数を書き換えられないので、結果は先に取り出す。
struct GesturePauseReasonsTests {
    @Test func 理由が一つでも残っていれば止まっている() {
        var reasons = GesturePauseReasons()
        #expect(!reasons.isPaused)
        let first = reasons.insert("a")
        #expect(first)  // 止まった
        let second = reasons.insert("b")
        #expect(!second)  // もう止まっている
        let removedFirst = reasons.remove("a")
        #expect(!removedFirst)  // まだ b が残る
        #expect(reasons.isPaused)
        let removedSecond = reasons.remove("b")
        #expect(removedSecond)  // 動けるようになった
        #expect(!reasons.isPaused)
        let again = reasons.remove("b")
        #expect(!again)  // ない理由を引いても変わらない
    }

    @Test func 同じ理由は何度足しても一つ() {
        var reasons = GesturePauseReasons()
        _ = reasons.insert("a")
        let again = reasons.insert("a")
        #expect(!again)
        let removed = reasons.remove("a")
        #expect(removed)
    }

    @Test func 止まっているときに別の理由を引いても止まったまま() {
        var reasons = GesturePauseReasons()
        _ = reasons.insert("a")
        let removed = reasons.remove("b")
        #expect(!removed)
        #expect(reasons.isPaused)
    }
}
