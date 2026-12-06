import Foundation
import SwiftUI
import Testing
@testable import Funpon

@MainActor
final class TextSizeTests {
    let key = "test.textSize"
    let suiteName = "dev.hidekingerz.funponTests.TextSize.\(UUID().uuidString)"
    let defaults: UserDefaults
    init() { defaults = UserDefaults(suiteName: suiteName)! }
    deinit { UserDefaults.standard.removePersistentDomain(forName: suiteName) }

    @Test func 倍率は標準1大1点2特大1点4() {
        #expect(TextSize.allCases.map(\.scale) == [1.0, 1.2, 1.4])
    }

    @Test func ラベルは標準と大と特大() {
        #expect(TextSize.allCases.map(\.label) == ["標準", "大", "特大"])
    }

    @Test func 未設定なら大() {
        #expect(TextSize.current(key: key, defaults: defaults) == .large)
    }

    @Test(arguments: ["huge", "", "Large"])
    func 不正な値なら大(_ stored: String) {
        defaults.set(stored, forKey: key)
        #expect(TextSize.current(key: key, defaults: defaults) == .large)
    }

    @Test func 保存した値を読む() {
        defaults.set("standard", forKey: key)
        #expect(TextSize.current(key: key, defaults: defaults) == .standard)
        defaults.set("extraLarge", forKey: key)
        #expect(TextSize.current(key: key, defaults: defaults) == .extraLarge)
    }

    @Test func 環境値の倍率は既定で1() {
        #expect(EnvironmentValues().funponTextScale == 1.0)
    }
}
