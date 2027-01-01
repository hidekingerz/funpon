import SwiftUI

/// 動きを `KeyChip` と同じ見た目で出す。VoiceOver には「動き 下、右」と伝える。
public struct GestureChip: View {
    @Environment(\.funponSelection) private var selection
    private let gesture: Gesture

    public init(_ gesture: Gesture) {
        self.gesture = gesture
    }

    public var body: some View {
        KeyChip(label: gesture.text, isSelected: selection != nil)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Self.accessibilityText(gesture))
    }

    static func accessibilityText(_ gesture: Gesture) -> String {
        "動き \(gesture.spokenText)"
    }
}
