import AppKit
import SwiftUI

/// 記録欄の編集の中身。矢印キーやドラッグの 1 画ごとに呼ぶ。
public struct GestureDraft: Equatable, Sendable {
    public private(set) var directions: [GestureDirection]

    public init(_ gesture: Gesture?) {
        directions = gesture?.directions ?? []
    }

    /// 直前と同じ方向と、5 画目は足さない。
    public mutating func append(_ direction: GestureDirection) {
        guard directions.count < Gesture.maxStrokes, directions.last != direction else { return }
        directions.append(direction)
    }

    public mutating func removeLast() {
        _ = directions.popLast()
    }

    /// 1 画もなければ nil。
    public var gesture: Gesture? { Gesture(directions) }
}

/// 動きを記録する欄。押すと記録中になり、矢印キーか、欄の上で左か右のボタンを押したまま動かして足す。
///
/// ⌫ で 1 画消す。⏎ か欄の外を押すと確定、esc でやめる。記録済みのときは × で消す。
/// 入力は、記録中だけ窓の中の `NSEvent` の監視で取る（tap には依存しない）。
public struct GestureRecorder: View {
    public enum Display: Equatable {
        /// 「動きを記録」
        case empty
        case recorded(Gesture)
        /// 空なら「ここでドラッグか、矢印キーを押す」
        case recording([GestureDirection])
        case rejected(String)
    }

    @Binding private var gesture: Gesture?
    private let validate: (Gesture) -> String?
    private let onRecordingChange: (Bool) -> Void
    /// 記録中の下書き。記録していないときは nil。
    @State private var draft: GestureDraft?
    @State private var rejection: String?

    /// - Parameters:
    ///   - validate: 入れてよければ nil。断るなら理由（`GestureText.duplicate` など）。
    ///   - onRecordingChange: 記録を始めたら true、終えたら false。アプリはこれで監視を止める。
    public init(
        gesture: Binding<Gesture?>,
        validate: @escaping (Gesture) -> String?,
        onRecordingChange: @escaping (Bool) -> Void
    ) {
        _gesture = gesture
        self.validate = validate
        self.onRecordingChange = onRecordingChange
    }

    public var body: some View {
        Field(display, onRecord: start, onClear: clear)
            .background {
                if draft != nil {
                    Capture(onInput: handle)
                }
            }
            .onChange(of: gesture) { rejection = nil }
            .onDisappear(perform: cancel)
    }

    private var display: Display {
        if let draft { return .recording(draft.directions) }
        if let rejection { return .rejected(rejection) }
        if let gesture { return .recorded(gesture) }
        return .empty
    }

    private func start() {
        guard draft == nil else { return }
        rejection = nil
        draft = GestureDraft(nil)
        onRecordingChange(true)
    }

    private func clear() {
        rejection = nil
        gesture = nil
    }

    private func handle(_ input: Input) {
        guard draft != nil else { return }
        switch input {
        case .key(.stroke(let direction)), .stroke(let direction): draft?.append(direction)
        case .key(.removeLast): draft?.removeLast()
        case .key(.confirm): confirm()
        case .key(.cancel): cancel()
        case .key(.ignored): break
        }
    }

    private func confirm() {
        guard let draft else { return }
        switch Self.outcome(of: draft, validate: validate) {
        case .unchanged:
            break
        case .accepted(let accepted):
            gesture = accepted
        case .rejected(let reason):
            rejection = reason
            Announcer.post(reason, priority: .high)
        }
        cancel()
    }

    /// 値を変えずに記録を終える。確定のあとの後始末にも使う。
    private func cancel() {
        guard draft != nil else { return }
        draft = nil
        onRecordingChange(false)
    }

    enum Outcome: Equatable {
        /// 1 画もない。今の値を残す。
        case unchanged
        case accepted(Gesture)
        case rejected(String)
    }

    nonisolated static func outcome(of draft: GestureDraft, validate: (Gesture) -> String?) -> Outcome {
        guard let gesture = draft.gesture else { return .unchanged }
        if let reason = validate(gesture) { return .rejected(reason) }
        return .accepted(gesture)
    }
}

// MARK: - 表示

extension GestureRecorder {
    /// 表示だけ。スナップショットはこれを撮る。
    public struct Field: View {
        @Environment(\.self) private var environment
        private let display: Display
        private let onRecord: () -> Void
        private let onClear: () -> Void

        public init(_ display: Display) {
            self.init(display, onRecord: {}, onClear: {})
        }

        init(_ display: Display, onRecord: @escaping () -> Void, onClear: @escaping () -> Void) {
            self.display = display
            self.onRecord = onRecord
            self.onClear = onClear
        }

        public var body: some View {
            HStack(spacing: 0) {
                content
                    .padding(.horizontal, Metrics.GestureRecorder.horizontalPadding)
                    .padding(.vertical, Metrics.GestureRecorder.verticalPadding)
                    .frame(maxWidth: .infinity, minHeight: Metrics.GestureRecorder.minHeight, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onRecord)
                    .focusable()
                    // 押した瞬間だけ受ける。確定の ⏎ を押し続けたときの繰り返しで、記録し直さない。
                    .onKeyPress(keys: [.space, .return], phases: .down) { _ in
                        onRecord()
                        return .handled
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Self.accessibilityText(display))
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction(.default, onRecord)
                if case .recorded = display {
                    Button(action: onClear) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, Metrics.GestureRecorder.horizontalPadding)
                    .accessibilityLabel("動きを消す")
                }
            }
            .frame(width: Metrics.GestureRecorder.width)
            .background(
                RoundedRectangle(cornerRadius: Metrics.GestureRecorder.cornerRadius)
                    .fill(Color.primary.opacity(Metrics.GestureRecorder.fillOpacity))
            )
            .overlay {
                // 記録中は枠を付ける。文言と中身も変わるので、色だけで示さない。
                if case .recording = display {
                    RoundedRectangle(cornerRadius: Metrics.GestureRecorder.cornerRadius)
                        .strokeBorder(
                            environment.funponAccent ?? .accentColor,
                            lineWidth: Metrics.GestureRecorder.recordingBorderWidth)
                }
            }
        }

        @ViewBuilder private var content: some View {
            switch display {
            case .empty:
                Text(Self.emptyText)
                    .foregroundStyle(.secondary)
            case .recorded(let gesture):
                GestureChip(gesture)
            case .recording(let directions):
                if let gesture = Gesture(directions) {
                    GestureChip(gesture)
                } else {
                    Text(Self.recordingText)
                        .foregroundStyle(.secondary)
                }
            case .rejected(let reason):
                SettingsAttention(reason)
            }
        }

        static let emptyText = "動きを記録"
        static let recordingText = "ここでドラッグか、矢印キーを押す"

        static func accessibilityText(_ display: Display) -> String {
            switch display {
            case .empty: emptyText
            case .recorded(let gesture): GestureChip.accessibilityText(gesture)
            case .recording(let directions):
                Gesture(directions).map { "記録中、\(GestureChip.accessibilityText($0))" } ?? recordingText
            case .rejected(let reason): reason
            }
        }
    }
}

// MARK: - 入力

extension GestureRecorder {
    /// 記録中のキーの役割。
    enum KeyInput: Equatable {
        case stroke(GestureDirection)
        case removeLast
        case confirm
        case cancel
        /// 使わないキー。ほかへ流さない。
        case ignored

        /// ⌘ の付くキーは nil（⌘W や ⌘Q は窓とアプリに渡す）。
        init?(keyCode: UInt16, modifiers: NSEvent.ModifierFlags) {
            guard !modifiers.contains(.command) else { return nil }
            self = switch keyCode {
            case 123: .stroke(.left)
            case 124: .stroke(.right)
            case 125: .stroke(.down)
            case 126: .stroke(.up)
            case 51: .removeLast
            case 36, 76: .confirm
            case 53: .cancel
            default: .ignored
            }
        }
    }

    enum Input: Equatable {
        case key(KeyInput)
        /// ドラッグで読めた 1 画。
        case stroke(GestureDirection)
    }

    /// 窓の座標（y が上向き）を、`GestureStrokeReader` が読む向き（y が下向き）にする。
    nonisolated static func strokePoint(_ locationInWindow: CGPoint) -> CGPoint {
        CGPoint(x: locationInWindow.x, y: -locationInWindow.y)
    }

    /// 欄の上でボタンを押してから離すまでの読み取り。左右どちらのボタンでも読む。
    struct FieldDrag {
        private let button: Int
        private var reader: GestureStrokeReader

        init(button: Int, start: CGPoint) {
            self.button = button
            reader = GestureStrokeReader(start: start, thresholds: .rightButton)
        }

        /// 1 画増えたら、その向き。始めたボタンのドラッグだけを読む。
        mutating func add(_ point: CGPoint, button: Int) -> GestureDirection? {
            guard button == self.button, reader.add(point) else { return nil }
            return reader.directions.last
        }

        /// 始めたボタンを離したら終わり。
        func ends(button: Int) -> Bool { button == self.button }
    }

    /// 欄の後ろに敷く。画面にあるあいだだけ、窓の中のイベントを監視する。記録中だけ置く。
    private struct Capture: NSViewRepresentable {
        let onInput: (Input) -> Void

        func makeNSView(context: Context) -> CaptureView {
            CaptureView(onInput: onInput)
        }

        func updateNSView(_ view: CaptureView, context: Context) {
            view.onInput = onInput
        }

        static func dismantleNSView(_ view: CaptureView, coordinator: ()) {
            view.stop()
        }
    }

    private final class CaptureView: NSView {
        var onInput: (Input) -> Void
        private var monitor: Any?
        private var windowObservers: [NSObjectProtocol] = []
        /// 欄の上でボタンを押しているあいだの読み取り。
        private var drag: FieldDrag?

        init(onInput: @escaping (Input) -> Void) {
            self.onInput = onInput
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            stop()
            guard let window else { return }
            monitor = NSEvent.addLocalMonitorForEvents(
                matching: [
                    .keyDown, .leftMouseDown, .leftMouseDragged, .leftMouseUp,
                    .rightMouseDown, .rightMouseDragged, .rightMouseUp,
                ]
            ) { [weak self] event in
                guard let self else { return event }
                return self.handle(event)
            }
            // 窓を閉じたときや、ほかのアプリへ移ったときは、画面から消えないことがあるので、ここでやめる。
            windowObservers = [NSWindow.didResignKeyNotification, NSWindow.willCloseNotification].map { name in
                NotificationCenter.default.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { self?.onInput(.key(.cancel)) }
                }
            }
        }

        func stop() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            windowObservers.forEach(NotificationCenter.default.removeObserver)
            windowObservers = []
            drag = nil
        }

        /// 使ったイベントは nil を返して、ほかへ流さない。
        private func handle(_ event: NSEvent) -> NSEvent? {
            switch event.type {
            case .keyDown:
                guard event.window === window,
                      let key = KeyInput(keyCode: event.keyCode, modifiers: event.modifierFlags)
                else { return event }
                // 記録を始めた ⏎ の押しっぱなしで、そのまま確定しないようにする。
                if !event.isARepeat { onInput(.key(key)) }
                return nil
            case .leftMouseDown, .rightMouseDown:
                guard event.window === window, bounds.contains(convert(event.locationInWindow, from: nil)) else {
                    // 欄の外を押すと確定。押した先はそのまま動かす。
                    onInput(.key(.confirm))
                    return event
                }
                drag = FieldDrag(button: event.buttonNumber, start: strokePoint(event.locationInWindow))
                return nil
            case .leftMouseDragged, .rightMouseDragged:
                // 読んでいるあいだは、もう一方のボタンも流さない（欄から右クリックメニューを出さない）。
                guard drag != nil else { return event }
                if let direction = drag?.add(strokePoint(event.locationInWindow), button: event.buttonNumber) {
                    onInput(.stroke(direction))
                }
                return nil
            case .leftMouseUp, .rightMouseUp:
                guard let current = drag else { return event }
                if current.ends(button: event.buttonNumber) { drag = nil }
                return nil
            default:
                return event
            }
        }
    }
}
