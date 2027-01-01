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
        for type in [CGEventType.leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel] {
            #expect(input(type) == .mouseDown)
        }
        #expect(input(.rightMouseUp) == nil)
        #expect(input(.rightMouseDragged) == nil)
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
