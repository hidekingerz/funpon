import SwiftUI

/// ジェスチャーのきっかけを選ぶ欄。右ボタンを選んでいるあいだは、アプリが下に `GestureHoldDelayPicker` を置く。
public struct GestureTriggerPicker: View {
    @Binding private var selection: GestureTrigger

    public init(selection: Binding<GestureTrigger>) {
        _selection = selection
    }

    public var body: some View {
        Picker("きっかけ", selection: $selection) {
            ForEach(GestureTrigger.allCases, id: \.self) { trigger in
                Text(trigger.label).tag(trigger)
            }
        }
    }
}
