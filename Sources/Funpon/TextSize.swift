import Foundation
import SwiftUI

/// パネルやピッカーの文字サイズ。倍率を、フォントとパネルの大きさに掛ける。部品の余白と角丸には掛けない。
/// HUD の文言とアイコンにも掛ける（`HUD(textScale:)`）。
///
/// 保存先のキーはアプリごとに違う（fuda は `panelTextSize`、tatami は `picker.textSize`）。
/// 保存済みの設定を引き継ぐため、キー名はアプリが渡す。
public enum TextSize: String, CaseIterable, Identifiable, Sendable {
    case standard
    case large
    case extraLarge

    public var id: String { rawValue }

    /// 設定画面のセグメントに出す名前。
    public var label: String {
        switch self {
        case .standard: "標準"
        case .large: "大"
        case .extraLarge: "特大"
        }
    }

    /// フォントとパネルの大きさに掛ける倍率。
    public var scale: CGFloat {
        switch self {
        case .standard: 1.0
        case .large: 1.2
        case .extraLarge: 1.4
        }
    }

    /// key に保存された文字サイズ。未設定や不正な値は大（両アプリの初期値）。
    public static func current(key: String, defaults: UserDefaults = .standard) -> TextSize {
        TextSize(rawValue: defaults.string(forKey: key) ?? "") ?? .large
    }
}

extension EnvironmentValues {
    /// Funpon の部品が読む文字サイズの倍率。アプリはパネルやピッカーの中身に `TextSize.scale` を流す。
    @Entry public var funponTextScale: CGFloat = 1.0
}
