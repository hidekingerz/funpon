import CoreGraphics
import Dispatch
import Funpon
import Testing
@testable import FunponGesture

/// tap も post もしない偽物。本物の入力には触らない。
@MainActor
private final class FakeSystem: GestureMonitorSystem {
    final class Tap: GestureTap {
        var isEnabled: Bool
        var diesOnEnable = false
        var isInvalidated = false
        init(enabled: Bool) { isEnabled = enabled }
        func setEnabled(_ enabled: Bool) { isEnabled = enabled && !diesOnEnable }
        func invalidate() {
            isEnabled = false
            isInvalidated = true
        }
    }

    struct Posted: Equatable {
        var type: CGEventType
        var location: CGPoint
        var marker: Int64
    }

    var canMakeTap = true
    var tapIsBornDead = false
    var taps: [Tap] = []
    var handler: GestureTapHandler?
    var posted: [Posted] = []
    /// 物理的なボタンの状態（HID）。預かったかどうかでは変わらない。
    var isRightButtonDown = true
    var frontmost: String?
    var onActivate: (@MainActor (String?) -> Void)?
    /// 取り消しても残しておき、遅れて届いた長押しを試す。
    var timers: [@MainActor () -> Void] = []
    var liveTimers: Set<Int> = []
    var delays: [Duration] = []

    func makeTap(
        eventTypes: [CGEventType], options: CGEventTapOptions, enabled: Bool, handler: @escaping GestureTapHandler
    ) -> (any GestureTap)? {
        guard canMakeTap else { return nil }
        let tap = Tap(enabled: enabled && !tapIsBornDead)
        taps.append(tap)
        self.handler = handler
        return tap
    }

    func post(_ event: CGEvent) {
        posted.append(.init(
            type: event.type, location: event.location, marker: event.getIntegerValueField(.eventSourceUserData)))
    }

    func frontmostBundleID() -> String? { frontmost }

    func observeActivation(_ handler: @escaping @MainActor (String?) -> Void) -> @MainActor () -> Void {
        onActivate = handler
        return { self.onActivate = nil }
    }

    func schedule(after delay: Duration, _ action: @escaping @MainActor () -> Void) -> @MainActor () -> Void {
        delays.append(delay)
        let index = timers.count
        timers.append(action)
        liveTimers.insert(index)
        return { self.liveTimers.remove(index) }
    }
}

@MainActor
struct GestureMonitorLifecycleTests {
    private let system = FakeSystem()
    private let monitor: GestureMonitor
    private let log = Log()

    @MainActor final class Log { var entries: [String] = [] }

    init() {
        monitor = GestureMonitor(system: system)
        let log = log
        monitor.onProgress = { log.entries.append("progress " + $0.map(\.symbol).joined()) }
        monitor.onGesture = { log.entries.append("gesture " + $0.gesture.text) }
        monitor.onEnded = { log.entries.append("ended") }
        monitor.onStopped = { log.entries.append("stopped") }
    }

    private func start(_ trigger: GestureTrigger = .rightButton, excluded: Set<String> = []) throws {
        try monitor.start(trigger: trigger, excludedBundleIDs: excluded)
    }

    /// 預かったら true。
    private func send(_ type: CGEventType, x: CGFloat = 0, y: CGFloat = 0, marked: Bool = false) throws -> Bool {
        // OS からの知らせの種類では、マウスの CGEvent を作れない。
        let isNotice = [.tapDisabledByTimeout, .tapDisabledByUserInput].contains(type)
        let event = try #require(CGEvent(
            mouseEventSource: nil, mouseType: isNotice ? .mouseMoved : type, mouseCursorPosition: CGPoint(x: x, y: y),
            mouseButton: .right))
        if marked { event.setIntegerValueField(.eventSourceUserData, value: GestureMonitor.replayMarker) }
        let handler = try #require(system.handler)
        return handler(type, event)
    }

    private func sendScroll(vertical: Int32, momentum: Int64 = 0) throws -> Bool {
        let event = try #require(CGEvent(
            scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: vertical, wheel2: 0, wheel3: 0))
        event.setIntegerValueField(.scrollWheelEventMomentumPhase, value: momentum)
        let handler = try #require(system.handler)
        return handler(.scrollWheel, event)
    }

    private func sendFlags(_ flags: CGEventFlags, x: CGFloat = 0) throws -> Bool {
        let event = try #require(CGEvent(
            mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: CGPoint(x: x, y: 0), mouseButton: .left))
        event.type = .flagsChanged
        event.flags = flags
        let handler = try #require(system.handler)
        return handler(.flagsChanged, event)
    }

    private func press(x: CGFloat) -> FakeSystem.Posted {
        .init(type: .rightMouseDown, location: CGPoint(x: x, y: 0), marker: GestureMonitor.replayMarker)
    }

    private func release(x: CGFloat) -> FakeSystem.Posted {
        .init(type: .rightMouseUp, location: CGPoint(x: x, y: 0), marker: GestureMonitor.replayMarker)
    }

    /// コールバックのあとに回した知らせを届ける。
    private func flush() async {
        await withCheckedContinuation { done in DispatchQueue.main.async { done.resume() } }
    }

    private func expectNothingHeld(_ location: SourceLocation = #_sourceLocation) {
        #expect(!monitor.isHoldingPress, sourceLocation: location)
        #expect(!monitor.hasHoldTimer, sourceLocation: location)
        #expect(system.liveTimers.isEmpty, sourceLocation: location)
    }

    // MARK: 右クリックと動き

    @Test func 動かさずに離すと_押下と解放を印を付けて送り直す() throws {
        try start()
        let down = try send(.rightMouseDown, x: 10)
        #expect(down)
        #expect(monitor.isHoldingPress && monitor.hasHoldTimer)
        let up = try send(.rightMouseUp, x: 12)
        #expect(up)
        #expect(system.posted == [press(x: 10), release(x: 12)])
        expectNothingHeld()
    }

    @Test func 動きは_コールバックを返したあとに知らせる() async throws {
        try start()
        _ = try send(.rightMouseDown)
        _ = try send(.rightMouseDragged, x: 30)
        let up = try send(.rightMouseUp, x: 30)
        #expect(up)
        #expect(log.entries.isEmpty)
        await flush()
        #expect(log.entries == ["progress →", "gesture →"])
        #expect(system.posted.isEmpty)
        expectNothingHeld()
    }

    @Test func 長押しで押下だけを送り直し_あとは素通し() throws {
        try start()
        _ = try send(.rightMouseDown, x: 10)
        system.liveTimers.remove(0)
        system.timers[0]()
        #expect(system.posted == [press(x: 10)])
        expectNothingHeld()
        let up = try send(.rightMouseUp, x: 10)
        #expect(!up)
    }

    @Test func 長押しのときに離れていれば_解放も送る() throws {
        try start()
        _ = try send(.rightMouseDown, x: 10)
        system.isRightButtonDown = false
        system.timers[0]()
        #expect(system.posted == [press(x: 10), release(x: 10)])
    }

    @Test func 前の押下の長押しは_次の押下に届かない() throws {
        try start()
        _ = try send(.rightMouseDown, x: 10)
        _ = try send(.rightMouseUp, x: 10)
        _ = try send(.rightMouseDown, x: 50)
        system.posted = []
        system.timers[0]()
        #expect(system.posted.isEmpty)
        #expect(monitor.isHoldingPress && monitor.hasHoldTimer)
        system.timers[1]()
        #expect(system.posted == [press(x: 50)])
    }

    @Test(arguments: [false, true])
    func もう一度押されたら_新しい押下に入れ替える(moved: Bool) async throws {
        try start()
        _ = try send(.rightMouseDown, x: 10)
        if moved { _ = try send(.rightMouseDragged, x: 50) }
        let again = try send(.rightMouseDown, x: 90)
        #expect(again)
        #expect(system.posted.isEmpty)
        #expect(monitor.isHoldingPress && monitor.hasHoldTimer)
        #expect(system.liveTimers == [1])
        _ = try send(.rightMouseUp, x: 90)
        #expect(system.posted == [press(x: 90), release(x: 90)])
        await flush()
        #expect(log.entries == (moved ? ["progress →", "ended"] : []))
        expectNothingHeld()
    }

    @Test func 印のあるイベントは何もせず返す() throws {
        try start()
        let down = try send(.rightMouseDown, marked: true)
        #expect(!down)
        expectNothingHeld()
        _ = try send(.rightMouseDown, x: 10)
        let up = try send(.rightMouseUp, marked: true)
        #expect(!up)
        #expect(monitor.isHoldingPress)
    }

    @Test func 長押しの時間は_渡さなければ初期値() throws {
        try start()
        _ = try send(.rightMouseDown)
        #expect(system.delays == [GestureTracker.holdFallback])
    }

    @Test func 渡した長押しの時間でタイマーを掛け_始め直すと入れ替わる() throws {
        try monitor.start(trigger: .rightButton, excludedBundleIDs: [], holdDelay: .milliseconds(700))
        _ = try send(.rightMouseDown, x: 10)
        try monitor.start(trigger: .rightButton, excludedBundleIDs: [], holdDelay: .milliseconds(200))
        _ = try send(.rightMouseDown, x: 50)
        #expect(system.delays == [.milliseconds(700), .milliseconds(200)])
        #expect(system.liveTimers == [1])
    }

    @Test(arguments: [(Duration.zero, 200), (.seconds(-1), 200), (.seconds(5), 1000)])
    func 範囲の外の長押しの時間は_端に寄せる(delay: Duration, milliseconds: Int) throws {
        try monitor.start(trigger: .rightButton, excludedBundleIDs: [], holdDelay: delay)
        _ = try send(.rightMouseDown)
        #expect(system.delays == [.milliseconds(milliseconds)])
    }

    // MARK: 止める・動かす

    @Test(arguments: [true, false])
    func 止めると預かった押下を送り直す(isDown: Bool) throws {
        try start()
        _ = try send(.rightMouseDown, x: 10)
        system.isRightButtonDown = isDown
        monitor.stop()
        #expect(system.posted == [press(x: 10)] + (isDown ? [] : [release(x: 10)]))
        expectNothingHeld()
        #expect(!monitor.isRunning)
        #expect(system.taps[0].isInvalidated)
        #expect(system.onActivate == nil)
        system.timers[0]()  // 遅れて届いた長押し
        let late = try send(.rightMouseDown)  // 遅れて届いたイベント
        #expect(!late)
        #expect(system.posted.count == (isDown ? 1 : 2))
    }

    @Test func 理由が重なっても_全部なくなるまで動かない() async throws {
        try start()
        _ = try send(.rightMouseDown, x: 10)
        _ = try send(.rightMouseDragged, x: 50)
        monitor.pause("a")
        #expect(system.posted == [press(x: 10)])
        expectNothingHeld()
        #expect(!system.taps[0].isEnabled)
        #expect(monitor.isRunning)
        monitor.pause("b")
        #expect(system.posted.count == 1)
        monitor.resume("a")
        #expect(!system.taps[0].isEnabled)
        let queued = try send(.rightMouseDown)  // 止める前に並んでいたイベント
        #expect(!queued)
        expectNothingHeld()
        monitor.resume("b")
        #expect(system.taps[0].isEnabled)
        let down = try send(.rightMouseDown)
        #expect(down)
        await flush()
        #expect(log.entries == ["progress →", "ended"])
    }

    @Test func 止めておいてから始めると_tapは無効のまま() throws {
        monitor.pause("a")
        try start()
        #expect(monitor.isRunning)
        #expect(!system.taps[0].isEnabled)
        monitor.resume("a")
        #expect(system.taps[0].isEnabled)
    }

    @Test func 動いているときに始めると_止めてから新しいきっかけで始める() throws {
        try start()
        _ = try send(.rightMouseDown, x: 10)
        try start(.control)
        #expect(system.posted == [press(x: 10)])
        expectNothingHeld()
        #expect(system.taps.count == 2)
        #expect(system.taps[0].isInvalidated && !system.taps[1].isInvalidated)
        #expect(monitor.isRunning)
    }

    @Test func tapを作れなければ投げて_止まったまま() {
        system.canMakeTap = false
        #expect(throws: GestureMonitor.StartError.tapUnavailable) { try start() }
        #expect(!monitor.isRunning)
        #expect(system.onActivate == nil)
    }

    @Test func 作ったtapが動いていなければ投げて_片付ける() {
        system.tapIsBornDead = true
        #expect(throws: GestureMonitor.StartError.tapUnavailable) { try start() }
        #expect(!monitor.isRunning)
        #expect(system.taps[0].isInvalidated)
        #expect(system.onActivate == nil)
    }

    @Test func 監視を手放すと_預かった押下を送り直して片付ける() throws {
        let system = FakeSystem()
        var monitor: GestureMonitor? = GestureMonitor(system: system)
        try monitor?.start(trigger: .rightButton, excludedBundleIDs: [])
        let event = try #require(CGEvent(
            mouseEventSource: nil, mouseType: .rightMouseDown, mouseCursorPosition: .zero, mouseButton: .right))
        _ = system.handler?(.rightMouseDown, event)
        monitor = nil
        #expect(system.posted == [press(x: 0)])
        #expect(system.taps[0].isInvalidated)
        #expect(system.liveTimers.isEmpty)
    }

    // MARK: OS に止められたとき

    @Test(arguments: [CGEventType.tapDisabledByTimeout, .tapDisabledByUserInput])
    func OSに止められたら_送り直してから再開する(type: CGEventType) async throws {
        try start()
        _ = try send(.rightMouseDown, x: 10)
        system.taps[0].isEnabled = false
        system.isRightButtonDown = false  // 止まっているあいだに離した
        let swallowed = try send(type)
        #expect(!swallowed)
        #expect(system.posted == [press(x: 10), release(x: 10)])
        expectNothingHeld()
        #expect(system.taps[0].isEnabled && monitor.isRunning)
        await flush()
        #expect(log.entries.isEmpty)
    }

    @Test func 再開できなければ_送り直して止まり_知らせる() async throws {
        try start()
        _ = try send(.rightMouseDown, x: 10)
        _ = try send(.rightMouseDragged, x: 50)
        system.taps[0].isEnabled = false
        system.taps[0].diesOnEnable = true
        _ = try send(.tapDisabledByUserInput)
        #expect(system.posted == [press(x: 10)])
        expectNothingHeld()
        #expect(!monitor.isRunning)
        #expect(system.taps[0].isInvalidated)
        await flush()
        #expect(log.entries == ["progress →", "ended", "stopped"])
    }

    @Test func 自分で止めているあいだの無効の知らせでは_再開しない() async throws {
        try start()
        monitor.pause("a")
        _ = try send(.tapDisabledByUserInput)
        #expect(!system.taps[0].isEnabled)
        #expect(monitor.isRunning)
        await flush()
        #expect(log.entries.isEmpty)
    }

    @Test func 動かすときにtapが死んでいたら_止まって知らせる() async throws {
        try start()
        monitor.pause("a")
        system.taps[0].diesOnEnable = true
        monitor.resume("a")
        #expect(!monitor.isRunning)
        #expect(system.taps[0].isInvalidated)
        await flush()
        #expect(log.entries == ["stopped"])
    }

    // MARK: 除外と修飾キー

    @Test func 除外したアプリが前面のあいだは預からない() throws {
        system.frontmost = "x"
        try start(excluded: ["x"])
        let down = try send(.rightMouseDown)
        #expect(!down)
        expectNothingHeld()
        system.onActivate?("y")
        let next = try send(.rightMouseDown)
        #expect(next)
    }

    @Test func 預かったまま除外したアプリで押されたら_古い押下を捨てる() throws {
        try start(excluded: ["x"])
        _ = try send(.rightMouseDown, x: 10)
        system.onActivate?("x")
        let down = try send(.rightMouseDown, x: 90)
        #expect(!down)
        expectNothingHeld()
        let up = try send(.rightMouseUp, x: 90)
        #expect(!up)
        #expect(system.posted.isEmpty)
    }

    @Test func 修飾キーは何も預からず_動きを知らせる() async throws {
        try start(.control)
        let on = try sendFlags([.maskControl])
        let move = try send(.mouseMoved, x: 70)
        let off = try sendFlags([], x: 70)
        #expect(!on && !move && !off)
        await flush()
        #expect(log.entries == ["progress →", "gesture →"])
        #expect(system.posted.isEmpty)
        expectNothingHeld()
    }

    @Test func 修飾キーで読んでいるときにスクロールしたら取り消す() async throws {
        try start(.control)
        _ = try sendFlags([.maskControl])
        _ = try send(.mouseMoved, x: 70)
        let scroll = try sendScroll(vertical: 4)
        _ = try sendFlags([], x: 70)
        #expect(!scroll)
        await flush()
        #expect(log.entries == ["progress →", "ended"])
    }

    @Test func 指が触れただけの知らせと慣性では取り消さない() async throws {
        try start(.control)
        _ = try sendFlags([.maskControl])
        let touch = try sendScroll(vertical: 0)
        _ = try send(.mouseMoved, x: 70)
        let inertia = try sendScroll(vertical: 4, momentum: 2)
        _ = try sendFlags([], x: 70)
        #expect(!touch && !inertia)
        await flush()
        #expect(log.entries == ["progress →", "gesture →"])
    }

    @Test func 右ボタンで読んでいるときはスクロールしても続ける() async throws {
        try start()
        _ = try send(.rightMouseDown)
        _ = try send(.rightMouseDragged, x: 70)
        let scroll = try sendScroll(vertical: 4)
        _ = try send(.rightMouseUp, x: 70)
        #expect(!scroll)
        await flush()
        #expect(log.entries == ["progress →", "gesture →"])
    }
}
