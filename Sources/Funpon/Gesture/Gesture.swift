import Foundation

/// 1 画の向き。画面座標（CGEvent）なので、下は y が増える向き。
public enum GestureDirection: String, Codable, Hashable, Sendable, CaseIterable {
    case left, right, up, down

    public var symbol: String {
        switch self {
        case .left: "←"
        case .right: "→"
        case .up: "↑"
        case .down: "↓"
        }
    }

    /// 読み上げに使う名前。
    public var spokenName: String {
        switch self {
        case .left: "左"
        case .right: "右"
        case .up: "上"
        case .down: "下"
        }
    }
}

/// 向きの並びで表すマウスの動き。
public struct Gesture: Codable, Hashable, Sendable {
    public static let maxStrokes = 4
    public let directions: [GestureDirection]

    /// 空、5 画以上、同じ方向の連続は nil。
    public init?(_ directions: [GestureDirection]) {
        guard (1...Self.maxStrokes).contains(directions.count),
              zip(directions, directions.dropFirst()).allSatisfy({ $0 != $1 })
        else { return nil }
        self.directions = directions
    }

    /// 保存した値も、作るときと同じ条件で受け付ける。
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let directions = try container.decode([GestureDirection].self, forKey: .directions)
        guard let gesture = Gesture(directions) else {
            throw DecodingError.dataCorruptedError(
                forKey: .directions, in: container, debugDescription: "ジェスチャーにできない向きの並び")
        }
        self = gesture
    }

    public var text: String { directions.map(\.symbol).joined() }
    public var spokenText: String { directions.map(\.spokenName).joined(separator: "、") }
}

/// ジェスチャーを始めるきっかけ。
public enum GestureTrigger: String, Codable, Hashable, Sendable, CaseIterable {
    case rightButton, control, option, command

    public var label: String {
        switch self {
        case .rightButton: "右ボタン"
        case .control: "⌃"
        case .option: "⌥"
        case .command: "⌘"
        }
    }

    public var isModifier: Bool { self != .rightButton }
}

/// 読み取ったジェスチャーと、その場所。
public struct GestureEvent: Equatable, Sendable {
    public let gesture: Gesture
    /// きっかけを押した位置（CGEvent の画面座標）。
    public let start: CGPoint
    /// 離した位置。
    public let end: CGPoint

    public init(gesture: Gesture, start: CGPoint, end: CGPoint) {
        self.gesture = gesture
        self.start = start
        self.end = end
    }
}
