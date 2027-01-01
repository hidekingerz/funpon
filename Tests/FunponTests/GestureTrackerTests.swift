import Foundation
import Testing
@testable import Funpon

// #expect は引数を書き換えられないので、handle の結果は先に取り出す。
private let nothing = GestureTracker.Output(swallow: false, effects: [])

struct GestureTrackerRightButtonTests {
    /// (100, 100) で右ボタンを押したところ。
    private func pressed() -> GestureTracker {
        var tracker = GestureTracker(trigger: .rightButton)
        _ = tracker.handle(.rightDown(CGPoint(x: 100, y: 100)))
        return tracker
    }

    /// 四角を描いて戻る点。先頭から n 個で n 画になる。
    private static let zigzag = [
        CGPoint(x: 130, y: 100), CGPoint(x: 130, y: 130), CGPoint(x: 100, y: 130),
        CGPoint(x: 100, y: 100), CGPoint(x: 130, y: 100),
    ]

    @Test func 長押しの待ち時間は300ミリ秒() {
        #expect(GestureTracker.holdFallback == .milliseconds(300))
    }

    @Test func 押下は預かって長押しを測り始める() {
        var tracker = GestureTracker(trigger: .rightButton)
        let down = tracker.handle(.rightDown(.zero))
        #expect(down == .init(swallow: true, effects: [.startHoldTimer]))
    }

    @Test func 動かさずに離すと右クリックを送り直す() {
        var tracker = GestureTracker(trigger: .rightButton)
        let down = tracker.handle(.rightDown(.zero))
        #expect(down == .init(swallow: true, effects: [.startHoldTimer]))
        let up = tracker.handle(.rightUp(.zero))
        #expect(up == .init(swallow: true, effects: [.cancelHoldTimer, .replayClick]))
    }

    @Test func 一画目で長押しをやめ_二画目からは読めた並びだけ知らせる() {
        var tracker = pressed()
        let first = tracker.handle(.rightDragged(CGPoint(x: 100, y: 130)))
        #expect(first == .init(swallow: true, effects: [.cancelHoldTimer, .progress([.down])]))
        let second = tracker.handle(.rightDragged(CGPoint(x: 130, y: 130)))
        #expect(second == .init(swallow: true, effects: [.progress([.down, .right])]))
    }

    @Test func 画が増えない動きは預かるだけ() {
        var tracker = pressed()
        let small = tracker.handle(.rightDragged(CGPoint(x: 110, y: 100)))
        #expect(small == .init(swallow: true, effects: []))
        _ = tracker.handle(.rightDragged(CGPoint(x: 130, y: 100)))
        let same = tracker.handle(.rightDragged(CGPoint(x: 160, y: 100)))
        #expect(same == .init(swallow: true, effects: []))
    }

    @Test func 画が増えない動きでも基準点は移す() {
        var tracker = pressed()
        _ = tracker.handle(.rightDragged(CGPoint(x: 130, y: 100)))
        _ = tracker.handle(.rightDragged(CGPoint(x: 160, y: 100)))
        let back = tracker.handle(.rightDragged(CGPoint(x: 136, y: 100)))
        #expect(back == .init(swallow: true, effects: [.progress([.right, .left])]))
    }

    @Test func 動かしたら離したあとに知らせ_右クリックは送り直さない() {
        var tracker = pressed()
        let drag = tracker.handle(.rightDragged(CGPoint(x: 100, y: 130)))
        #expect(drag == .init(swallow: true, effects: [.cancelHoldTimer, .progress([.down])]))
        let up = tracker.handle(.rightUp(CGPoint(x: 102, y: 133)))
        let event = GestureEvent(
            gesture: Gesture([.down])!, start: CGPoint(x: 100, y: 100), end: CGPoint(x: 102, y: 133))
        #expect(up == .init(swallow: true, effects: [.recognized(event)]))
        let next = tracker.handle(.rightDown(.zero))
        #expect(next == .init(swallow: true, effects: [.startHoldTimer]))
    }

    @Test func 四画は知らせる() {
        var tracker = pressed()
        for point in Self.zigzag.prefix(4) { _ = tracker.handle(.rightDragged(point)) }
        let up = tracker.handle(.rightUp(CGPoint(x: 100, y: 100)))
        let event = GestureEvent(
            gesture: Gesture([.right, .down, .left, .up])!,
            start: CGPoint(x: 100, y: 100), end: CGPoint(x: 100, y: 100))
        #expect(up == .init(swallow: true, effects: [.recognized(event)]))
    }

    @Test func 五画以上は知らせず終わる() {
        var tracker = pressed()
        for point in Self.zigzag { _ = tracker.handle(.rightDragged(point)) }
        let up = tracker.handle(.rightUp(CGPoint(x: 130, y: 100)))
        #expect(up == .init(swallow: true, effects: [.ended]))
        let next = tracker.handle(.rightDown(.zero))
        #expect(next == .init(swallow: true, effects: [.startHoldTimer]))
    }

    @Test func 長押しで押下を送り直し_離すまで素通し() {
        var tracker = pressed()
        let hold = tracker.handle(.holdElapsed)
        #expect(hold == .init(swallow: false, effects: [.replayPress]))
        let drag = tracker.handle(.rightDragged(CGPoint(x: 200, y: 100)))
        #expect(drag == nothing)
        let again = tracker.handle(.holdElapsed)
        #expect(again == nothing)
        let up = tracker.handle(.rightUp(CGPoint(x: 200, y: 100)))
        #expect(up == nothing)
        let next = tracker.handle(.rightDown(.zero))
        #expect(next.swallow)  // 次の押下はまた預かる
    }

    @Test func 素通しのあいだに止められたら待ちに戻る() {
        var tracker = pressed()
        _ = tracker.handle(.holdElapsed)
        let pause = tracker.handle(.pause)
        #expect(pause == nothing)
        // 解放を受け取らなくても、次の押下はまた預かって読む。
        let down = tracker.handle(.rightDown(.zero))
        #expect(down == .init(swallow: true, effects: [.startHoldTimer]))
        let drag = tracker.handle(.rightDragged(CGPoint(x: 30, y: 0)))
        #expect(drag == .init(swallow: true, effects: [.cancelHoldTimer, .progress([.right])]))
    }

    @Test func 動かしたあとの長押しは何もしない() {
        var tracker = pressed()
        _ = tracker.handle(.rightDragged(CGPoint(x: 100, y: 130)))
        let hold = tracker.handle(.holdElapsed)
        #expect(hold == nothing)
        // 預かったままなので、離すと知らせる。
        let up = tracker.handle(.rightUp(CGPoint(x: 100, y: 130)))
        #expect(up.swallow && up.effects.count == 1)
    }

    @Test func 待ちのときのドラッグと解放と長押しと停止は何もしない() {
        var tracker = GestureTracker(trigger: .rightButton)
        for input in [GestureTracker.Input.rightDragged(.zero), .rightUp(.zero), .holdElapsed, .pause] {
            let out = tracker.handle(input)
            #expect(out == nothing)
        }
        let down = tracker.handle(.rightDown(.zero))
        #expect(down == .init(swallow: true, effects: [.startHoldTimer]))
    }

    @Test func 預かっている最中に止められたら押下を送り直す() {
        var tracker = pressed()
        let pause = tracker.handle(.pause)
        #expect(pause == .init(swallow: false, effects: [.cancelHoldTimer, .replayPress]))
        let up = tracker.handle(.rightUp(.zero))
        #expect(up == nothing)
        let next = tracker.handle(.rightDown(.zero))
        #expect(next == .init(swallow: true, effects: [.startHoldTimer]))
    }

    @Test func 動きの途中で止められたら押下を送り直し_表示を消す() {
        var tracker = pressed()
        _ = tracker.handle(.rightDragged(CGPoint(x: 100, y: 130)))
        let pause = tracker.handle(.pause)
        #expect(pause == .init(swallow: false, effects: [.cancelHoldTimer, .replayPress, .ended]))
        let up = tracker.handle(.rightUp(CGPoint(x: 100, y: 130)))
        #expect(up == nothing)
    }

    @Test func 預かり中にもう一度押されたら_新しい押下で始め直す() {
        var tracker = GestureTracker(trigger: .rightButton)
        _ = tracker.handle(.rightDown(.zero))
        let again = tracker.handle(.rightDown(.zero))
        #expect(again == .init(swallow: true, effects: [.cancelHoldTimer, .startHoldTimer]))
        let up = tracker.handle(.rightUp(.zero))
        #expect(up == .init(swallow: true, effects: [.cancelHoldTimer, .replayClick]))
    }

    @Test func 動きの途中でもう一度押されたら_表示を消して新しい位置から読む() {
        var tracker = GestureTracker(trigger: .rightButton)
        _ = tracker.handle(.rightDown(.zero))
        _ = tracker.handle(.rightDragged(CGPoint(x: 30, y: 0)))
        let again = tracker.handle(.rightDown(CGPoint(x: 100, y: 100)))
        #expect(again == .init(swallow: true, effects: [.cancelHoldTimer, .ended, .startHoldTimer]))
        _ = tracker.handle(.rightDragged(CGPoint(x: 100, y: 130)))
        let up = tracker.handle(.rightUp(CGPoint(x: 100, y: 130)))
        let event = GestureEvent(
            gesture: Gesture([.down])!, start: CGPoint(x: 100, y: 100), end: CGPoint(x: 100, y: 130))
        #expect(up == .init(swallow: true, effects: [.recognized(event)]))
    }

    @Test func 修飾キー側の入力は無視して状態を変えない() {
        var tracker = pressed()
        let others: [GestureTracker.Input] = [
            .modifiers(.triggerOnly, at: .zero), .modifiers(.none, at: .zero),
            .modifiers(.other, at: .zero), .moved(CGPoint(x: 500, y: 0)), .keyDown, .mouseDown,
        ]
        for input in others {
            let out = tracker.handle(input)
            #expect(out == nothing)
        }
        let up = tracker.handle(.rightUp(CGPoint(x: 100, y: 100)))
        #expect(up == .init(swallow: true, effects: [.cancelHoldTimer, .replayClick]))
    }
}

struct GestureTrackerModifierTests {
    /// (0, 0) で ⌃ だけを押したところ。
    private func reading() -> GestureTracker {
        var tracker = GestureTracker(trigger: .control)
        _ = tracker.handle(.modifiers(.triggerOnly, at: .zero))
        return tracker
    }

    /// 四角を描いて戻る点。先頭から n 個で n 画になる。
    private static let zigzag = [
        CGPoint(x: 60, y: 0), CGPoint(x: 60, y: 30), CGPoint(x: 30, y: 30),
        CGPoint(x: 30, y: 0), CGPoint(x: 60, y: 0),
    ]

    @Test(arguments: [GestureTrigger.control, .option, .command])
    func 修飾キーは離したあとに知らせ_何も預からない(trigger: GestureTrigger) {
        var tracker = GestureTracker(trigger: trigger)
        let press = tracker.handle(.modifiers(.triggerOnly, at: .zero))
        #expect(press == nothing)
        let move = tracker.handle(.moved(CGPoint(x: 60, y: 0)))
        #expect(move == .init(swallow: false, effects: [.progress([.right])]))
        let release = tracker.handle(.modifiers(.none, at: CGPoint(x: 60, y: 0)))
        let event = GestureEvent(gesture: Gesture([.right])!, start: .zero, end: CGPoint(x: 60, y: 0))
        #expect(release == .init(swallow: false, effects: [.recognized(event)]))
    }

    @Test func 読み中にもう一度triggerOnlyが来ても始点を変えない() {
        var tracker = reading()
        let again = tracker.handle(.modifiers(.triggerOnly, at: CGPoint(x: 50, y: 0)))
        #expect(again == nothing)
        let move = tracker.handle(.moved(CGPoint(x: 60, y: 0)))
        #expect(move.effects == [.progress([.right])])
    }

    @Test func 画が増えない動きでも基準点は移す() {
        var tracker = reading()
        _ = tracker.handle(.moved(CGPoint(x: 60, y: 0)))
        let same = tracker.handle(.moved(CGPoint(x: 90, y: 0)))
        #expect(same == nothing)
        let back = tracker.handle(.moved(CGPoint(x: 60, y: 0)))
        #expect(back == .init(swallow: false, effects: [.progress([.right, .left])]))
    }

    @Test(arguments: [GestureTracker.Input.keyDown, .mouseDown, .modifiers(.other, at: .zero)])
    func キーやクリックやほかの修飾キーで取り消し_離すまで読み直さない(cancel: GestureTracker.Input) {
        var tracker = reading()
        _ = tracker.handle(.moved(CGPoint(x: 60, y: 0)))
        let cancelled = tracker.handle(cancel)
        #expect(cancelled == .init(swallow: false, effects: [.ended]))
        let later: [GestureTracker.Input] = [
            .modifiers(.triggerOnly, at: .zero), .moved(CGPoint(x: 200, y: 0)), .keyDown,
            .modifiers(.triggerOnly, at: .zero), .moved(CGPoint(x: 400, y: 0)),
            .modifiers(.none, at: .zero),
        ]
        for input in later {
            let out = tracker.handle(input)
            #expect(out == nothing)
        }
        // 離したあとは、また読む。
        _ = tracker.handle(.modifiers(.triggerOnly, at: .zero))
        let move = tracker.handle(.moved(CGPoint(x: 60, y: 0)))
        #expect(move.effects == [.progress([.right])])
    }

    @Test(arguments: [GestureTracker.Input.keyDown, .mouseDown, .modifiers(.other, at: .zero)])
    func 表示を出す前の取り消しはendedを出さない(cancel: GestureTracker.Input) {
        var tracker = reading()
        let cancelled = tracker.handle(cancel)
        #expect(cancelled == nothing)
        let move = tracker.handle(.moved(CGPoint(x: 200, y: 0)))
        #expect(move == nothing)
    }

    @Test(arguments: [false, true])
    func 取り消し中に止められたら待ちに戻る(afterReading: Bool) {
        var tracker = afterReading ? reading() : GestureTracker(trigger: .control)
        _ = tracker.handle(afterReading ? .keyDown : .modifiers(.other, at: .zero))
        let pause = tracker.handle(.pause)
        #expect(pause == nothing)
        _ = tracker.handle(.modifiers(.triggerOnly, at: .zero))
        let move = tracker.handle(.moved(CGPoint(x: 60, y: 0)))
        #expect(move.effects == [.progress([.right])])
    }

    @Test func ほかの修飾キーを先に押していたら_全部離すまで読まない() {
        var tracker = GestureTracker(trigger: .control)
        // ⌥ を押し、⌃ を足して、⌥ を離す。
        let inputs: [GestureTracker.Input] = [
            .modifiers(.other, at: .zero), .modifiers(.other, at: .zero), .modifiers(.triggerOnly, at: .zero),
            .moved(CGPoint(x: 200, y: 0)), .modifiers(.none, at: .zero),
        ]
        for input in inputs {
            let out = tracker.handle(input)
            #expect(out == nothing)
        }
        // 全部離したあとに、きっかけだけを押すと読む。
        _ = tracker.handle(.modifiers(.triggerOnly, at: .zero))
        let move = tracker.handle(.moved(CGPoint(x: 60, y: 0)))
        #expect(move.effects == [.progress([.right])])
    }

    @Test func 揺れだけなら何も知らせない() {
        var tracker = reading()
        let move = tracker.handle(.moved(CGPoint(x: 59, y: 0)))
        #expect(move == nothing)
        let release = tracker.handle(.modifiers(.none, at: CGPoint(x: 59, y: 0)))
        #expect(release == nothing)
    }

    @Test func 五画以上は知らせず終わる() {
        var tracker = reading()
        for point in Self.zigzag { _ = tracker.handle(.moved(point)) }
        let release = tracker.handle(.modifiers(.none, at: CGPoint(x: 60, y: 0)))
        #expect(release == .init(swallow: false, effects: [.ended]))
    }

    @Test func 読み中に止められたら表示を消して待ちに戻る() {
        var tracker = reading()
        _ = tracker.handle(.moved(CGPoint(x: 60, y: 0)))
        let pause = tracker.handle(.pause)
        #expect(pause == .init(swallow: false, effects: [.ended]))
        let release = tracker.handle(.modifiers(.none, at: .zero))
        #expect(release == nothing)
    }

    @Test func 表示を出す前に止められたら何も出さず待ちに戻る() {
        var tracker = reading()
        let pause = tracker.handle(.pause)
        #expect(pause == nothing)
        let move = tracker.handle(.moved(CGPoint(x: 200, y: 0)))
        #expect(move == nothing)
    }

    @Test func 待ちのときの入力は何もしない() {
        var tracker = GestureTracker(trigger: .control)
        let inputs: [GestureTracker.Input] = [
            .moved(CGPoint(x: 200, y: 0)), .keyDown, .mouseDown, .pause, .holdElapsed,
            .modifiers(.other, at: .zero), .modifiers(.none, at: .zero),
        ]
        for input in inputs {
            let out = tracker.handle(input)
            #expect(out == nothing)
        }
        _ = tracker.handle(.modifiers(.triggerOnly, at: .zero))
        let move = tracker.handle(.moved(CGPoint(x: 60, y: 0)))
        #expect(move.effects == [.progress([.right])])
    }

    @Test func きっかけが修飾キーのとき右ボタンは預からない() {
        var tracker = GestureTracker(trigger: .control)
        let down = tracker.handle(.rightDown(.zero))
        #expect(down == nothing)
        _ = tracker.handle(.modifiers(.triggerOnly, at: .zero))
        for input in [GestureTracker.Input.rightDown(.zero), .rightDragged(CGPoint(x: 200, y: 0)), .holdElapsed, .rightUp(.zero)] {
            let out = tracker.handle(input)
            #expect(out == nothing)
        }
        // 右ボタンの入力は、読みかけを変えない。
        let move = tracker.handle(.moved(CGPoint(x: 60, y: 0)))
        #expect(move.effects == [.progress([.right])])
    }
}
