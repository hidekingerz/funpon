import AppKit

/// パネルやピッカーを出す窓。閉じるボタンだけを出し、タイトルバーは透明、背景をドラッグして動かせる。
///
/// キー操作、閉じる条件、閉じたときに元のアプリへ戻す処理は、アプリ側のサブクラスか持ち主が持つ。
/// 表示（`makeKeyAndOrderFront`、`NSApp.activate()`）もアプリが行う。
@MainActor
open class FloatingPanel: NSPanel {
    /// - Parameters:
    ///   - contentSize: 文字サイズが標準のときの大きさ。
    ///   - activates: 開いたときにアプリを前面に出すか。false なら非アクティブ化パネルにして、
    ///     呼び出し元のアプリのフォーカスを残す（fuda）。検索欄に入力させるなら true（tatami）。
    public init(contentSize: CGSize, activates: Bool) {
        var style: NSWindow.StyleMask = [.titled, .fullSizeContentView, .closable]
        if !activates {
            style.insert(.nonactivatingPanel)
        }
        super.init(
            contentRect: CGRect(origin: .zero, size: contentSize),
            styleMask: style,
            backing: .buffered,
            defer: true
        )
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        // しまうボタンと拡大ボタンは使えない（灰色で出る）ので隠す。閉じるボタンは、マウスで閉じる手段として残す。
        standardWindowButton(.miniaturizeButton)?.isHidden = true
        standardWindowButton(.zoomButton)?.isHidden = true
    }

    /// 非アクティブ化パネルでもキーウィンドウになれるようにする。
    override open var canBecomeKey: Bool { true }
    override open var canBecomeMain: Bool { false }

    /// 基準の大きさに文字サイズの倍率を掛けた大きさ。
    nonisolated public static func size(base: CGSize, scale: CGFloat) -> CGSize {
        CGSize(width: base.width * scale, height: base.height * scale)
    }

    /// 可視領域 visible の中で、横は中央、縦は中央より可視領域の高さの 1 割上に置く原点。
    nonisolated public static func origin(for size: CGSize, in visible: CGRect) -> CGPoint {
        CGPoint(x: visible.midX - size.width / 2, y: visible.midY - size.height / 2 + visible.height * 0.1)
    }

    /// 中身を size にして、マウスのある画面の中央やや上に置く。表示はしない。
    public func place(size: CGSize) {
        setContentSize(size)
        guard let visible = NSScreen.underMouse?.visibleFrame else { return }
        setFrameOrigin(Self.origin(for: frame.size, in: visible))
    }
}
