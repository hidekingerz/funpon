import CoreGraphics
import Funpon
import Testing
@testable import FunponGesture

private let modifierTriggers: [GestureTrigger] = [.control, .option, .command]

@MainActor
struct GestureMonitorPlanTests {
    @Test func 右ボタンは預かれるtapで右ボタンだけを見る() {
        #expect(GestureMonitor.eventTypes(for: .rightButton) == [.rightMouseDown, .rightMouseUp, .rightMouseDragged])
        #expect(GestureMonitor.tapOptions(for: .rightButton) == .defaultTap)
    }

    @Test(arguments: modifierTriggers)
    func 修飾キーは聞くだけのtapで見る(trigger: GestureTrigger) {
        #expect(GestureMonitor.eventTypes(for: trigger) == [
            .flagsChanged, .keyDown, .mouseMoved, .leftMouseDown, .rightMouseDown, .otherMouseDown,
            .scrollWheel,
        ])
        #expect(GestureMonitor.tapOptions(for: trigger) == .listenOnly)
    }

    @Test func 修飾キーはきっかけだけが立っているときだけ読み始める() {
        #expect(GestureMonitor.modifiers(from: [.maskControl], trigger: .control) == .triggerOnly)
        #expect(GestureMonitor.modifiers(from: [.maskControl, .maskAlternate], trigger: .control) == .other)
        #expect(GestureMonitor.modifiers(from: [.maskAlternate], trigger: .control) == .other)
        #expect(GestureMonitor.modifiers(from: [], trigger: .control) == GestureTracker.Modifiers.none)
        #expect(GestureMonitor.modifiers(from: [.maskControl, .maskNonCoalesced], trigger: .control) == .triggerOnly)
        #expect(GestureMonitor.modifiers(from: [.maskAlternate], trigger: .option) == .triggerOnly)
        #expect(GestureMonitor.modifiers(from: [.maskCommand], trigger: .command) == .triggerOnly)
        #expect(GestureMonitor.modifiers(from: [.maskCommand, .maskShift], trigger: .command) == .other)
    }

    @Test func 右ボタンのイベントを入力に訳す() {
        let point = CGPoint(x: 3, y: 4)
        func input(_ type: CGEventType) -> GestureTracker.Input? {
            GestureMonitor.input(for: type, flags: [.maskControl], location: point, trigger: .rightButton)
        }
        #expect(input(.rightMouseDown) == .rightDown(point))
        #expect(input(.rightMouseDragged) == .rightDragged(point))
        #expect(input(.rightMouseUp) == .rightUp(point))
        for type in [CGEventType.flagsChanged, .keyDown, .mouseMoved, .leftMouseDown, .otherMouseDown, .scrollWheel] {
            #expect(input(type) == nil)
        }
    }

    @Test func 修飾キーのイベントを入力に訳す() {
        let point = CGPoint(x: 3, y: 4)
        func input(_ type: CGEventType, _ flags: CGEventFlags = [.maskControl]) -> GestureTracker.Input? {
            GestureMonitor.input(for: type, flags: flags, location: point, trigger: .control)
        }
        #expect(input(.flagsChanged) == .modifiers(.triggerOnly, at: point))
        #expect(input(.flagsChanged, []) == .modifiers(.none, at: point))
        #expect(input(.flagsChanged, [.maskControl, .maskShift]) == .modifiers(.other, at: point))
        #expect(input(.mouseMoved) == .moved(point))
        #expect(input(.keyDown) == .keyDown)
        for type in [CGEventType.leftMouseDown, .rightMouseDown, .otherMouseDown] {
            #expect(input(type) == .mouseDown)
        }
        #expect(input(.rightMouseUp) == nil)
        #expect(input(.rightMouseDragged) == nil)
    }

    @Test(arguments: modifierTriggers)
    func スクロールは自分で動かしたときだけ取り消す(trigger: GestureTrigger) {
        func input(_ isUserScroll: Bool, _ trigger: GestureTrigger) -> GestureTracker.Input? {
            GestureMonitor.input(
                for: .scrollWheel, flags: [], location: .zero, isUserScroll: isUserScroll, trigger: trigger)
        }
        #expect(input(true, trigger) == .mouseDown)
        #expect(input(false, trigger) == nil)
        #expect(input(true, .rightButton) == nil)
    }

    private func scroll(
        _ units: CGScrollEventUnit = .pixel, vertical: Int32 = 0, horizontal: Int32 = 0
    ) throws -> CGEvent {
        try #require(CGEvent(
            scrollWheelEvent2Source: nil, units: units, wheelCount: 2, wheel1: vertical, wheel2: horizontal, wheel3: 0))
    }

    @Test func 量のあるスクロールは自分で動かしたもの() throws {
        #expect(GestureMonitor.isUserScroll(try scroll(vertical: 4)))
        #expect(GestureMonitor.isUserScroll(try scroll(horizontal: -4)))
        // ホイールのマウス。
        #expect(GestureMonitor.isUserScroll(try scroll(.line, vertical: 1)))
    }

    @Test(arguments: [
        CGEventField.scrollWheelEventDeltaAxis1, .scrollWheelEventDeltaAxis2,
        .scrollWheelEventFixedPtDeltaAxis1, .scrollWheelEventFixedPtDeltaAxis2,
        .scrollWheelEventPointDeltaAxis1, .scrollWheelEventPointDeltaAxis2,
    ])
    func どれか一つの量があれば数える(field: CGEventField) throws {
        let event = try scroll()
        event.setIntegerValueField(field, value: 1)
        #expect(GestureMonitor.isUserScroll(event))
    }

    // 1 は began、4 は ended、8 は cancelled、128 は may begin。
    @Test(arguments: [Int64(0), 1, 4, 8, 128])
    func 量が0の知らせは数えない(phase: Int64) throws {
        let event = try scroll()
        event.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase)
        #expect(!GestureMonitor.isUserScroll(event))
    }

    // 1 は begin、2 は continue、3 は end。
    @Test(arguments: [Int64(1), 2, 3])
    func 慣性のスクロールは数えない(momentum: Int64) throws {
        let event = try scroll(vertical: 4)
        event.setIntegerValueField(.scrollWheelEventMomentumPhase, value: momentum)
        #expect(!GestureMonitor.isUserScroll(event))
    }

    @Test func 除外したアプリが前面なら_始まる入力だけを止める() {
        func excluded(_ input: GestureTracker.Input, _ frontmost: String?) -> Bool {
            GestureMonitor.isExcludedStart(input, frontmost: frontmost, excluded: ["a", "b"])
        }
        #expect(excluded(.rightDown(.zero), "a"))
        #expect(excluded(.modifiers(.triggerOnly, at: .zero), "b"))
        #expect(!excluded(.rightDown(.zero), "c"))
        #expect(!excluded(.rightDown(.zero), nil))
        // 始まったあとの入力は、終わりまで tracker に渡す。
        let others: [GestureTracker.Input] = [
            .rightDragged(.zero), .rightUp(.zero), .modifiers(.none, at: .zero), .modifiers(.other, at: .zero),
            .moved(.zero), .keyDown, .mouseDown, .pause, .holdElapsed,
        ]
        for input in others { #expect(!excluded(input, "a")) }
    }

    @Test func 取り消したあとと古い世代の長押しは受け取らない() {
        var timer = HoldTimerGeneration()
        let first = timer.start()
        let second = timer.start()
        let stale = timer.fire(first)
        #expect(!stale)
        let current = timer.fire(second)
        #expect(current)
        let twice = timer.fire(second)
        #expect(!twice)
        let third = timer.start()
        timer.cancel()
        let cancelled = timer.fire(third)
        #expect(!cancelled)
    }
}
