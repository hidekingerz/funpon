import Foundation

/// きっかけの状態機械。入力はイベント、出力は「何をするか」。
/// イベントの監視・タイマー・送り直しは、これを包む側が受け持つ。
public struct GestureTracker: Sendable {
    /// 右ボタンを動かさずに押し続けたとき、預かるのをやめるまでの時間の初期値。選べる値は `GestureHoldDelay`。
    public static let holdFallback: Duration = .milliseconds(300)

    /// いま押されている修飾キー。
    public enum Modifiers: Equatable, Sendable { case triggerOnly, none, other }

    public enum Input: Equatable, Sendable {
        // 右ボタン
        case rightDown(CGPoint), rightDragged(CGPoint), rightUp(CGPoint)
        case holdElapsed                      // 殻のタイマーが長押しの時間がたったと知らせる
        // 修飾キー
        case modifiers(Modifiers, at: CGPoint)
        case moved(CGPoint)
        case keyDown, mouseDown
        // どちらも
        case pause                            // 監視が止まる直前に殻が送る
    }

    public enum Effect: Equatable, Sendable {
        case startHoldTimer, cancelHoldTimer
        case replayPress                      // 預かった押下を送り直す
        case replayClick                      // 預かった押下と、いまの解放を送り直す
        case progress([GestureDirection])     // ここまで読めた
        case recognized(GestureEvent)         // 離したあと。1〜4 画
        case ended                            // progress を出したあと、一致なしで終わった
    }

    public struct Output: Equatable, Sendable {
        public var swallow: Bool              // このイベントを預かるか（右ボタンだけ true になりうる）
        public var effects: [Effect]
    }

    /// 読んでいる途中の軌跡。
    private struct Stroke: Sendable {
        let start: CGPoint
        var reader: GestureStrokeReader

        init(start: CGPoint, thresholds: GestureStrokeReader.Thresholds) {
            self.start = start
            self.reader = GestureStrokeReader(start: start, thresholds: thresholds)
        }

        /// 1 画でも読めていれば、progress を出している。
        var hasProgress: Bool { !reader.directions.isEmpty }

        /// 離したときの知らせ。1 画も読めていないときの扱いは、呼ぶ側で決める。
        func finish(at end: CGPoint) -> Effect {
            guard let gesture = reader.gesture else { return .ended }
            return .recognized(GestureEvent(gesture: gesture, start: start, end: end))
        }
    }

    private enum State: Sendable {
        case idle
        case holding(Stroke)    // 右ボタンの押下を預かっている
        case passingThrough     // 押下を送り直した。離すまで素通し
        case reading(Stroke)    // 修飾キーで読んでいる
        case cancelled          // 修飾キーで取り消した。全部離すまで読まない
    }

    private let trigger: GestureTrigger
    private var state = State.idle

    public init(trigger: GestureTrigger) {
        self.trigger = trigger
    }

    public mutating func handle(_ input: Input) -> Output {
        trigger.isModifier ? handleModifier(input) : handleRightButton(input)
    }

    private mutating func handleRightButton(_ input: Input) -> Output {
        switch (state, input) {
        case (.idle, .rightDown(let point)):
            state = .holding(Stroke(start: point, thresholds: .rightButton))
            return Output(swallow: true, effects: [.startHoldTimer])

        // 解放を取り逃した。古い押下は捨てる（殻は預かるイベントを新しい押下に入れ替える）。
        case (.holding(let stroke), .rightDown(let point)):
            state = .holding(Stroke(start: point, thresholds: .rightButton))
            let ended: [Effect] = stroke.hasProgress ? [.ended] : []
            return Output(swallow: true, effects: [.cancelHoldTimer] + ended + [.startHoldTimer])

        case (.holding(var stroke), .rightDragged(let point)):
            let added = stroke.reader.add(point)
            // 基準点は画が増えなくても移るので、増えないときも残す。
            state = .holding(stroke)
            guard added else { return Output(swallow: true, effects: []) }
            let directions = stroke.reader.directions
            let cancel: [Effect] = directions.count == 1 ? [.cancelHoldTimer] : []
            return Output(swallow: true, effects: cancel + [.progress(directions)])

        case (.holding(let stroke), .holdElapsed) where !stroke.hasProgress:
            state = .passingThrough
            return Output(swallow: false, effects: [.replayPress])

        case (.holding(let stroke), .rightUp(let point)):
            state = .idle
            let effects: [Effect] = stroke.hasProgress
                ? [stroke.finish(at: point)]
                : [.cancelHoldTimer, .replayClick]
            return Output(swallow: true, effects: effects)

        case (.holding(let stroke), .pause):
            state = .idle
            let ended: [Effect] = stroke.hasProgress ? [.ended] : []
            return Output(swallow: false, effects: [.cancelHoldTimer, .replayPress] + ended)

        case (.passingThrough, .rightUp), (.passingThrough, .pause):
            state = .idle
            return Output(swallow: false, effects: [])

        default:
            return Output(swallow: false, effects: [])
        }
    }

    /// 修飾キーは、どの入力も預からない。
    private mutating func handleModifier(_ input: Input) -> Output {
        var effects: [Effect] = []
        switch (state, input) {
        case (.idle, .modifiers(.triggerOnly, let point)):
            state = .reading(Stroke(start: point, thresholds: .modifier))

        // ほかの修飾キーが先に立っていた。あとで離して、きっかけだけになっても読まない。
        case (.idle, .modifiers(.other, _)):
            state = .cancelled

        case (.reading(var stroke), .moved(let point)):
            if stroke.reader.add(point) {
                effects = [.progress(stroke.reader.directions)]
            }
            state = .reading(stroke)

        case (.reading(let stroke), .keyDown),
             (.reading(let stroke), .mouseDown),
             (.reading(let stroke), .modifiers(.other, _)):
            state = .cancelled
            effects = stroke.hasProgress ? [.ended] : []

        case (.reading(let stroke), .modifiers(.none, let point)):
            state = .idle
            effects = stroke.hasProgress ? [stroke.finish(at: point)] : []

        case (.reading(let stroke), .pause):
            state = .idle
            effects = stroke.hasProgress ? [.ended] : []

        case (.cancelled, .modifiers(.none, _)), (.cancelled, .pause):
            state = .idle

        default:
            break
        }
        return Output(swallow: false, effects: effects)
    }
}
