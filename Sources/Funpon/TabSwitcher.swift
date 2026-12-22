import SwiftUI

/// パネルのタブの切り替え。検索欄の左に置く。
///
/// 選択中のタブは、一覧の選択行と同じ色（`SelectionColors`）で塗る。1 つのパネルで「選択中」の色を 2 つにしない。
/// キー（⇥、⇧⇥、⌘1〜）はアプリが受ける。Tab キーのフォーカスは受けない（検索欄から動かさないため）。
public struct TabSwitcher<Value: Hashable>: View {
    /// タブ 1 つ。
    public struct Tab {
        public let value: Value
        public let label: String

        public init(_ value: Value, label: String) {
            self.value = value
            self.label = label
        }
    }

    @Environment(\.self) private var environment
    private let tabs: [Tab]
    @Binding private var selection: Value

    public init(_ tabs: [Tab], selection: Binding<Value>) {
        self.tabs = tabs
        _selection = selection
    }

    public var body: some View {
        let colors = SelectionColors(environment: environment)
        HStack(spacing: Metrics.TabSwitcher.spacing) {
            ForEach(tabs, id: \.value) { tab in
                let isSelected = selection == tab.value
                Button {
                    selection = tab.value
                } label: {
                    Text(tab.label)
                        .funponFont(.tab, weight: isSelected ? .semibold : .regular)
                        .foregroundStyle(isSelected ? AnyShapeStyle(Color(colors.text)) : AnyShapeStyle(.primary))
                        .padding(.horizontal, Metrics.TabSwitcher.horizontalPadding)
                        .padding(.vertical, Metrics.TabSwitcher.verticalPadding)
                        .background(
                            RoundedRectangle(cornerRadius: Metrics.TabSwitcher.cornerRadius)
                                .fill(isSelected ? Color(colors.fill) : Color.clear)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .focusable(false)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(Metrics.TabSwitcher.containerPadding)
        .background(RoundedRectangle(cornerRadius: Metrics.TabSwitcher.containerCornerRadius).fill(.quaternary))
    }
}
