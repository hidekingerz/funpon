import Foundation
import Testing
@testable import Funpon

struct GestureTests {
    @Test func 空と五画以上と同じ方向の連続は作れない() {
        #expect(Gesture([]) == nil)
        #expect(Gesture([.left, .right, .left, .right, .left]) == nil)
        #expect(Gesture([.left, .left]) == nil)
        #expect(Gesture([.down, .right])?.text == "↓→")
        #expect(Gesture([.down, .right])?.spokenText == "下、右")
    }

    @Test func 保存して読み戻せ_壊れた並びは読めない() throws {
        let gesture = try #require(Gesture([.down, .right]))
        let data = try JSONEncoder().encode(gesture)
        #expect(try JSONDecoder().decode(Gesture.self, from: data) == gesture)
        let bad = Data(#"{"directions":["left","left"]}"#.utf8)
        #expect(throws: (any Error).self) { try JSONDecoder().decode(Gesture.self, from: bad) }
    }

    @Test func 方向の記号と読み() {
        #expect(GestureDirection.allCases.map(\.symbol) == ["←", "→", "↑", "↓"])
        #expect(GestureDirection.allCases.map(\.spokenName) == ["左", "右", "上", "下"])
    }

    @Test func きっかけの名前() {
        #expect(GestureTrigger.allCases.map(\.label) == ["右ボタン", "⌃", "⌥", "⌘"])
        #expect(GestureTrigger.allCases.map(\.isModifier) == [false, true, true, true])
    }
}
