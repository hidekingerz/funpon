import AppKit
import SwiftUI

/// 設定ウインドウ。macOS 標準の設定画面と同じく、ツールバーのタブで切り替える。
///
/// 幅と高さは各タブの中身が `.frame` で決める（部品は強制しない）。タブを切り替えると、上端を動かさずに
/// 高さを中身に合わせる。ドラッグでのリサイズはしない。閉じたら前のアプリへフォーカスを返す。
@MainActor
public final class SettingsWindow {
    /// ツールバーに並ぶタブ 1 つ。
    public struct Tab {
        public let label: String
        public let image: NSImage?
        /// タブの中身。`@ViewBuilder` が返す `some View` をそのまま NSHostingController に渡すと、
        /// isolated conformance の警告が出るので、AnyView で受ける。
        public let content: AnyView

        public init(label: String, image: NSImage?, content: AnyView) {
            self.label = label
            self.image = image
            self.content = content
        }

        /// SF Symbol の名前からアイコンを作る。
        public init(label: String, systemSymbolName: String, content: AnyView) {
            self.init(
                label: label,
                image: NSImage(systemSymbolName: systemSymbolName, accessibilityDescription: label),
                content: content
            )
        }
    }

    private let tabController: TabController
    private var closeObserver: NSObjectProtocol?

    /// tabs の順でツールバーに並べる。一般を先頭、権限を最後に置く（design-system.md）。
    public init(tabs: [Tab]) {
        tabController = TabController()
        tabController.tabStyle = .toolbar
        // フェードさせると、新しいタブの中身が古い高さのまま見えてからずれるので、切り替えは一度に行う。
        tabController.transitionOptions = []
        for tab in tabs {
            let hosting = NSHostingController(rootView: tab.content)
            hosting.sizingOptions = .preferredContentSize
            // タブを切り替えると、ウインドウのタイトルがタブの名前になる（macOS 標準の設定画面と同じ）。
            hosting.title = tab.label
            let item = NSTabViewItem(viewController: hosting)
            item.label = tab.label
            item.image = tab.image
            tabController.addTabViewItem(item)
        }
    }

    /// 今選ばれているタブの番号。
    public var selectedTabIndex: Int {
        tabController.selectedTabViewItemIndex
    }

    private lazy var window: NSWindow = {
        let window = ClosableWindow(contentViewController: tabController)
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        // 別のデスクトップや全画面のアプリを見ているときも、今の画面に出す。
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        window.center()
        // メニューバーアプリは窓を閉じてもアクティブなままで、キー操作が前のアプリに届かないので、
        // 閉じたら前のアプリへフォーカスを返す。
        closeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification, object: window, queue: .main
        ) { _ in
            MainActor.assumeIsolated { NSApp.deactivate() }
        }
        return window
    }()

    /// index のタブを選んで前面に出す。nil や範囲外なら前回のタブのまま開く。
    public func show(tab index: Int? = nil) {
        if let index = Self.clampedIndex(index, count: tabController.tabViewItems.count) {
            tabController.selectedTabViewItemIndex = index
        }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        // アプリが前面に出してもらえない場合でも、ウインドウは前に出す。
        window.orderFrontRegardless()
        tabController.clearInitialFocus()
    }

    /// 上端の位置を変えずに、中身の高さの差だけウインドウの高さを変えた枠。
    /// AppKit の座標は下が原点なので、上端を保つには高さの差だけ下端を動かす。
    nonisolated public static func frame(resizing frame: NSRect, contentHeightDelta delta: CGFloat) -> NSRect {
        NSRect(x: frame.minX, y: frame.minY - delta, width: frame.width, height: frame.height + delta)
    }

    /// ⌘W か。設定ウインドウを閉じるキー。メインメニューに「閉じる」がなくても効くよう、窓が受ける。
    nonisolated static func isCloseShortcut(characters: String?, modifiers: NSEvent.ModifierFlags) -> Bool {
        characters?.lowercased() == "w"
            && modifiers.intersection(.deviceIndependentFlagsMask).subtracting([.capsLock, .numericPad, .function]) == .command
    }

    /// 0..<count に入る番号だけを返す。
    nonisolated static func clampedIndex(_ index: Int?, count: Int) -> Int? {
        guard let index, (0..<count).contains(index) else { return nil }
        return index
    }
}

/// ⌘W で閉じる窓。
private final class ClosableWindow: NSWindow {
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.type == .keyDown,
           SettingsWindow.isCloseShortcut(characters: event.charactersIgnoringModifiers, modifiers: event.modifierFlags) {
            performClose(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}

/// タブを切り替える前に、新しいタブの中身の高さへウインドウを合わせる。
/// NSTabViewController に任せると、中身を差し替えてからウインドウを伸ばすので、
/// 新しい中身が古い高さのまま一瞬見えて、そのあと下へずれる。
private final class TabController: NSTabViewController {
    override func tabView(_ tabView: NSTabView, willSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, willSelect: tabViewItem)
        guard let window = view.window, let next = tabViewItem?.viewController else { return }
        let delta = next.view.fittingSize.height - view.frame.height
        guard abs(delta) > 0.5 else { return }
        window.setFrame(SettingsWindow.frame(resizing: window.frame, contentHeightDelta: delta), display: true)
    }

    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        clearInitialFocus()
    }

    /// AppKit はタブを選んだときや窓が key になったときに、最初のテキスト欄を入力待ちにする。
    /// 開いただけで打った文字が欄の中身を置き換えないよう、フォーカスを外す。
    /// SwiftUI のレイアウトのあとに AppKit が選び直すので、1 拍遅らせる。
    func clearInitialFocus() {
        DispatchQueue.main.async { [weak self] in
            self?.view.window?.makeFirstResponder(nil)
        }
    }
}
