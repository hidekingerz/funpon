import SwiftUI
import Testing
@testable import Funpon

/// 選択中の地と文字の色。どのアクセント色でも、文字と地の比が 4.5:1 以上になることを確かめる。
struct SelectionColorsTests {
    /// macOS のアクセント色（`NSColor.controlAccentColor` のライトとダーク）と、tatami の緑。
    static let accents: [(name: String, red: Float, green: Float, blue: Float)] = [
        ("青", 0, 122, 255),
        ("赤（ライト）", 224, 56, 62),
        ("赤（ダーク）", 255, 82, 87),
        ("橙", 247, 130, 27),
        ("黄（ライト）", 255, 199, 38),
        ("黄（ダーク）", 255, 198, 0),
        ("緑", 98, 186, 70),
        ("紫（ライト）", 149, 61, 150),
        ("紫（ダーク）", 165, 80, 167),
        ("桃", 247, 79, 158),
        ("tatami の緑", 115, 158, 92),
        ("白", 255, 255, 255),
        ("黒", 0, 0, 0),
    ]

    static func color(_ accent: (name: String, red: Float, green: Float, blue: Float)) -> Color.Resolved {
        Color.Resolved(red: accent.red / 255, green: accent.green / 255, blue: accent.blue / 255)
    }

    @Test(arguments: accents.map(\.name))
    func 文字と地の比は4点5以上(name: String) throws {
        let accent = try #require(Self.accents.first { $0.name == name })
        let colors = SelectionColors(accent: Self.color(accent))
        #expect(SelectionColors.contrast(colors.text, colors.fill) >= 4.5)
        #expect(SelectionColors.contrast(colors.secondaryText, colors.fill) >= 4.5)
        #expect(SelectionColors.contrast(colors.text, colors.chipFill) >= 4.5)
    }

    @Test func 青は白い文字() {
        let colors = SelectionColors(accent: Self.color(Self.accents[0]))
        #expect(colors.text == SelectionColors.white)
        // 地は、アクセント色を黒で 18% 暗くした色。
        #expect(abs(colors.fill.green - 122.0 / 255 * 0.82) < 0.001)
        #expect(abs(colors.fill.blue - 0.82) < 0.001)
    }

    @Test func 黄は黒い文字() {
        let colors = SelectionColors(accent: Self.color(Self.accents[4]))
        #expect(colors.text == SelectionColors.black)
    }

    @Test func 白で足りるなら白を選ぶ() {
        // 桃は、白でも黒でも 4.5 以上になる。慣れた見た目の白を選ぶ。
        let colors = SelectionColors(accent: Self.color(Self.accents[9]))
        #expect(SelectionColors.contrast(SelectionColors.white, colors.fill) >= 4.5)
        #expect(colors.text == SelectionColors.white)
    }

    @Test func 比の計算() {
        #expect(abs(SelectionColors.contrast(SelectionColors.white, SelectionColors.black) - 21) < 0.01)
        #expect(SelectionColors.contrast(SelectionColors.white, SelectionColors.white) == 1)
    }
}
