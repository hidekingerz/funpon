import AppKit

extension NSScreen {
    /// マウスのある画面。見つからなければ `NSScreen.main`。パネルや HUD を出す画面を決めるのに使う。
    @MainActor
    public static var underMouse: NSScreen? {
        let mouse = NSEvent.mouseLocation
        return screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? main
    }
}
