import AppKit
import SwiftUI
import Testing
@testable import Funpon

@MainActor
struct SettingsWindowTests {
    @Test func コマンドWだけが閉じるキー() {
        #expect(SettingsWindow.isCloseShortcut(characters: "w", modifiers: .command))
        #expect(SettingsWindow.isCloseShortcut(characters: "W", modifiers: [.command, .capsLock]))
        #expect(!SettingsWindow.isCloseShortcut(characters: "w", modifiers: [.command, .shift]))
        #expect(!SettingsWindow.isCloseShortcut(characters: "w", modifiers: [.command, .option]))
        #expect(!SettingsWindow.isCloseShortcut(characters: "w", modifiers: []))
        #expect(!SettingsWindow.isCloseShortcut(characters: "q", modifiers: .command))
        #expect(!SettingsWindow.isCloseShortcut(characters: nil, modifiers: .command))
    }

    @Test func 高さを変えても上端は動かない() {
        let current = NSRect(x: 100, y: 400, width: 420, height: 337)
        let grown = SettingsWindow.frame(resizing: current, contentHeightDelta: 164)
        #expect(grown.maxY == current.maxY)
        #expect(grown.height == 501)
        #expect(grown.minX == current.minX)
        #expect(grown.width == current.width)

        let shrunk = SettingsWindow.frame(resizing: grown, contentHeightDelta: -264)
        #expect(shrunk.maxY == current.maxY)
        #expect(shrunk.height == 237)
    }

    @Test(arguments: [
        (Int?.none, 4, Int?.none),
        (0, 4, 0),
        (2, 4, 2),
        (3, 4, 3),
        (4, 4, nil),
        (-1, 4, nil),
        (0, 0, nil),
    ])
    func タブの番号は範囲内だけ受ける(index: Int?, count: Int, expected: Int?) {
        #expect(SettingsWindow.clampedIndex(index, count: count) == expected)
    }

    @Test func 最初は先頭のタブ() {
        let window = SettingsWindow(tabs: Self.tabs)
        #expect(window.selectedTabIndex == 0)
    }

    @Test func SF_Symbolからタブを作れる() {
        let tab = SettingsWindow.Tab(label: "一般", systemSymbolName: "gearshape", content: AnyView(Text("x")))
        #expect(tab.label == "一般")
        #expect(tab.image != nil)
    }

    static var tabs: [SettingsWindow.Tab] {
        [
            .init(label: "一般", systemSymbolName: "gearshape", content: AnyView(Text("一般").frame(width: 420))),
            .init(label: "ショートカット", systemSymbolName: "keyboard", content: AnyView(Text("キー").frame(width: 520, height: 560))),
            .init(label: "権限", systemSymbolName: "lock.shield", content: AnyView(Text("権限").frame(width: 420))),
        ]
    }
}
