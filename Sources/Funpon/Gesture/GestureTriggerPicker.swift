import SwiftUI

/// ジェスチャーのきっかけを選ぶ欄。右ボタンを選んでいるあいだは、下に右クリックメニューの注意を補足の書式で出す。
public struct GestureTriggerPicker: View {
    @Binding private var selection: GestureTrigger

    public init(selection: Binding<GestureTrigger>) {
        _selection = selection
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Metrics.GestureTriggerPicker.spacing) {
            Picker("きっかけ", selection: $selection) {
                ForEach(GestureTrigger.allCases, id: \.self) { trigger in
                    Text(trigger.label).tag(trigger)
                }
            }
            if selection == .rightButton {
                Text(GestureText.rightButtonNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
