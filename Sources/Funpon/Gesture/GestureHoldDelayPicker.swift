import SwiftUI

/// 右クリックメニューが出る長押しまでの時間を選ぶ欄。下に右クリックメニューの注意を補足の書式で出す。
/// きっかけに右ボタンを選んでいるあいだだけ、`GestureTriggerPicker` の真下に置く。
public struct GestureHoldDelayPicker: View {
    @Binding private var selection: Duration

    public init(selection: Binding<Duration>) {
        _selection = selection
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Metrics.GestureHoldDelayPicker.spacing) {
            Picker("長押しまでの時間", selection: $selection) {
                ForEach(GestureHoldDelay.choices, id: \.self) { delay in
                    Text(GestureHoldDelay.label(delay)).tag(delay)
                }
            }
            Text(GestureText.rightButtonNote(holdDelay: selection))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
