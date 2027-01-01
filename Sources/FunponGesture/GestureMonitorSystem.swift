import AppKit
import CoreGraphics

/// tap に届いたイベントを受け取る。預かる（ほかへ流さない）なら true。
typealias GestureTapHandler = @MainActor (CGEventType, CGEvent) -> Bool

/// 動いている tap。
@MainActor
protocol GestureTap: AnyObject {
    var isEnabled: Bool { get }
    func setEnabled(_ enabled: Bool)
    /// 二度と handler を呼ばず、tap を片付ける。コールバックの中から呼んでもよい。
    func invalidate()
}

/// `GestureMonitor` が OS に頼むこと。テストでは偽物に替えて、tap も post もせずに流れを確かめる。
@MainActor
protocol GestureMonitorSystem: AnyObject {
    func makeTap(
        eventTypes: [CGEventType], options: CGEventTapOptions, enabled: Bool, handler: @escaping GestureTapHandler
    ) -> (any GestureTap)?
    func post(_ event: CGEvent)
    /// 右ボタンが、いま物理的に押されているか（HID の状態）。
    var isRightButtonDown: Bool { get }
    func frontmostBundleID() -> String?
    /// 前面のアプリが替わるたびに呼ぶ。返したものを呼ぶと、やめる。
    func observeActivation(_ handler: @escaping @MainActor (String?) -> Void) -> @MainActor () -> Void
    /// 返したものを呼ぶと、取り消す。
    func schedule(after delay: Duration, _ action: @escaping @MainActor () -> Void) -> @MainActor () -> Void
}

/// 本物。
@MainActor
final class LiveGestureMonitorSystem: GestureMonitorSystem {
    func makeTap(
        eventTypes: [CGEventType], options: CGEventTapOptions, enabled: Bool, handler: @escaping GestureTapHandler
    ) -> (any GestureTap)? {
        LiveGestureTap(eventTypes: eventTypes, options: options, enabled: enabled, handler: handler)
    }

    func post(_ event: CGEvent) {
        event.post(tap: .cgSessionEventTap)
    }

    /// HID の表だけで決める。tap より手前の、物理的なボタンの状態だから。
    /// セッションの表（`.combinedSessionState`）は見ない。session の tap で預かった押下は、そこに載らないかもしれない。
    /// 載らないなら、長押しと停止のたびに「離れている」とみなして解放まで送り、メニューを押したまま選べなくなる。
    /// 代わりに、HID を通らない入力（画面共有や、合成したイベント）で右ボタンを押し続けているときは、
    /// 長押しと停止で、押下だけでなくクリックになる。これは受け入れる。
    /// 預かっているあいだの HID の表の値は、実機で確かめること。
    var isRightButtonDown: Bool {
        CGEventSource.buttonState(.hidSystemState, button: .right)
    }

    func frontmostBundleID() -> String? {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    }

    func observeActivation(_ handler: @escaping @MainActor (String?) -> Void) -> @MainActor () -> Void {
        let center = NSWorkspace.shared.notificationCenter
        let observer = center.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { notification in
            let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            let bundleID = app?.bundleIdentifier
            MainActor.assumeIsolated { handler(bundleID) }
        }
        return { center.removeObserver(observer) }
    }

    func schedule(after delay: Duration, _ action: @escaping @MainActor () -> Void) -> @MainActor () -> Void {
        let task = Task {
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            action()
        }
        return { task.cancel() }
    }
}

/// `CGEventTap` を main の実行ループで回す。
@MainActor
private final class LiveGestureTap: GestureTap {
    private var handler: GestureTapHandler?
    private var port: CFMachPort?
    private var source: CFRunLoopSource?

    init?(eventTypes: [CGEventType], options: CGEventTapOptions, enabled: Bool, handler: @escaping GestureTapHandler) {
        self.handler = handler
        let mask = eventTypes.reduce(CGEventMask(0)) { $0 | (1 << CGEventMask($1.rawValue)) }
        // 自分への参照は数えない。invalidate が、port を片付け終えるまで自分を持ち続ける。
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: options, eventsOfInterest: mask,
            callback: gestureTapCallback, userInfo: Unmanaged.passUnretained(self).toOpaque())
        else { return nil }
        self.port = port
        guard let source = CFMachPortCreateRunLoopSource(nil, port, 0) else {
            CFMachPortInvalidate(port)
            return nil
        }
        self.source = source
        CGEvent.tapEnable(tap: port, enable: enabled)
        // メニューを開いているあいだも届くように、common で回す。
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    var isEnabled: Bool { port.map(CGEvent.tapIsEnabled(tap:)) ?? false }

    func setEnabled(_ enabled: Bool) {
        guard let port else { return }
        CGEvent.tapEnable(tap: port, enable: enabled)
    }

    func invalidate() {
        guard let port, let source else { return }
        handler = nil
        CGEvent.tapEnable(tap: port, enable: false)
        self.port = nil
        self.source = nil
        // 自分のコールバックの中で port を壊さないよう、片付けはコールバックを返したあとにする。
        // それまで self を持ち、userInfo が宙に浮かないようにする。
        let parts = PortParts(tap: self, port: port, source: source)
        DispatchQueue.main.async { parts.tearDown() }
    }

    func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        handler?(type, event) ?? false
    }

    private struct PortParts {
        let tap: LiveGestureTap
        let port: CFMachPort
        let source: CFRunLoopSource

        @MainActor func tearDown() {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            CFMachPortInvalidate(port)
        }
    }
}

/// C のコールバック。source は main の実行ループにだけ足すので、いつも main で呼ばれる。
private func gestureTapCallback(
    proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    let unchanged = Unmanaged.passUnretained(event)
    guard let userInfo else { return unchanged }
    let tap = Unmanaged<LiveGestureTap>.fromOpaque(userInfo).takeUnretainedValue()
    nonisolated(unsafe) let event = event  // 同じスレッドの中で渡すだけ
    let swallow = MainActor.assumeIsolated { tap.handle(type, event) }
    return swallow ? nil : unchanged
}
