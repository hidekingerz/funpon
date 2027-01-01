import AppKit
import Testing
@testable import Funpon

struct GestureRecorderTests {
    @Test func 下書きは同じ方向の連続と五画目を足さない() {
        var draft = GestureDraft(nil)
        draft.append(.left); draft.append(.left)
        #expect(draft.directions == [.left])
        [.up, .right, .down, .left].forEach { draft.append($0) }
        #expect(draft.directions == [.left, .up, .right, .down])
        draft.removeLast()
        #expect(draft.gesture?.text == "←↑→")
        #expect(GestureDraft(nil).gesture == nil)
    }

    @Test func 下書きは今の値から始められて空でも消せる() {
        var draft = GestureDraft(Gesture([.down]))
        #expect(draft.directions == [.down])
        draft.removeLast()
        draft.removeLast()
        #expect(draft.directions.isEmpty)
    }

    @Test func 確定は入れる値と断る理由と変更なしに分かれる() {
        var draft = GestureDraft(nil)
        #expect(GestureRecorder.outcome(of: draft) { _ in "理由" } == .unchanged)
        draft.append(.down)
        #expect(GestureRecorder.outcome(of: draft) { _ in nil } == .accepted(Gesture([.down])!))
        #expect(GestureRecorder.outcome(of: draft) { _ in "理由" } == .rejected("理由"))
    }

    @Test func 記録中のキーの役割() {
        func input(_ keyCode: UInt16, _ modifiers: NSEvent.ModifierFlags = []) -> GestureRecorder.KeyInput? {
            GestureRecorder.KeyInput(keyCode: keyCode, modifiers: modifiers)
        }
        // 矢印キーには .function と .numericPad が付いて届く。
        #expect(input(123, [.function, .numericPad]) == .stroke(.left))
        #expect(input(124) == .stroke(.right))
        #expect(input(125) == .stroke(.down))
        #expect(input(126) == .stroke(.up))
        #expect(input(51) == .removeLast)
        #expect(input(36) == .confirm)
        #expect(input(76) == .confirm)
        #expect(input(53) == .cancel)
        #expect(input(0) == .ignored)
        // ⌘W や ⌘Q は窓とアプリに渡す。
        #expect(input(13, .command) == nil)
    }

    @Test func 欄の上で下へ動かすと下と読む() {
        // 窓の座標は y が上向き。下へ動かすと y が減る。
        var reader = GestureStrokeReader(
            start: GestureRecorder.strokePoint(CGPoint(x: 100, y: 100)), thresholds: .rightButton)
        let added = reader.add(GestureRecorder.strokePoint(CGPoint(x: 100, y: 60)))
        #expect(added)
        #expect(reader.directions == [.down])
    }

    @Test(arguments: [0, 1])
    func 欄のドラッグは左右どちらでも読み始めたボタンだけで終わる(button: Int) {
        var drag = GestureRecorder.FieldDrag(button: button, start: .zero)
        let other = 1 - button
        let ignored = drag.add(CGPoint(x: 40, y: 0), button: other)
        #expect(ignored == nil)
        #expect(!drag.ends(button: other))
        let added = drag.add(CGPoint(x: 40, y: 0), button: button)
        #expect(added == .right)
        #expect(drag.ends(button: button))
    }
}
