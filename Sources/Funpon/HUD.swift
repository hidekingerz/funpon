import AppKit
import OSLog
import SwiftUI

/// 操作の結果を、マウスのある画面の下寄りに短く出す HUD。
///
/// 前面のアプリを奪わないよう、非アクティブ化パネルで出す。`.canJoinAllSpaces` なので、表示中にデスクトップを
/// 切り替えてもどの空間（フルスクリーン空間を含む）でも見えたままになる。`.transient` は Mission Control / Exposé に
/// 関するもので、そこでは HUD を窓として扱わない。続けて出すと前の表示を置き換える。
@MainActor
public final class HUD {
    /// 結果の重さ。アイコンと表示時間と読み上げの優先度を決める。
    public enum Style: Equatable, Sendable {
        /// 成功。`checkmark.circle`。
        case success
        /// 失敗。`xmark.circle`。成功より長く出し、読み上げの優先度を上げる。
        case failure
        /// 一部だけ成功。`exclamationmark.triangle`。失敗と同じ扱い。
        case partial
        /// 操作そのものを表すアイコン（例: fuda のゴミ箱 `trash`）。成功と同じ扱い。
        case other(symbolName: String)

        /// アイコンの名前から重さを決める。design-system.md の「HUD のアイコン」の 3 つは結果として扱う。
        public init(symbolName: String) {
            switch symbolName {
            case "checkmark.circle": self = .success
            case "xmark.circle": self = .failure
            case "exclamationmark.triangle": self = .partial
            default: self = .other(symbolName: symbolName)
            }
        }

        public var symbolName: String {
            switch self {
            case .success: "checkmark.circle"
            case .failure: "xmark.circle"
            case .partial: "exclamationmark.triangle"
            case .other(let symbolName): symbolName
            }
        }

        /// ユーザーが次に何かをしなければならない知らせか。
        var needsAttention: Bool {
            switch self {
            case .failure, .partial: true
            case .success, .other: false
            }
        }
    }

    /// 1 回の表示を指す札。`show` が返す。`hide(_:)` に渡すと、その表示がまだ出ているときだけ消す。
    public struct Presentation: Equatable, Sendable {
        let id: Int
    }

    /// いま出ている表示の札を持つ。続けて出すと、前の札は今の表示を指さなくなる。
    struct Presentations {
        private(set) var current: Presentation?
        private var lastID = 0

        mutating func begin() -> Presentation {
            lastID += 1
            let presentation = Presentation(id: lastID)
            current = presentation
            return presentation
        }

        mutating func end() {
            current = nil
        }

        func isCurrent(_ presentation: Presentation) -> Bool {
            current == presentation
        }
    }

    /// 1 行に収める文言の幅の上限。これを超える文は折り返す。
    nonisolated static let maxTextWidth: CGFloat = 520
    /// 消えるときのフェードの長さ（秒）。
    nonisolated static let fadeDuration: TimeInterval = 0.3
    /// マウスが離れてから消えるまでの最短の時間。
    nonisolated static let minimumResumeDelay: Duration = .seconds(1)
    /// 消えない表示（`showPersistent`、`showProgress`）の安全のための上限。呼び忘れても残り続けないようにする。
    nonisolated static let persistentTimeout: Duration = .seconds(30)

    /// 中身の寸法。
    enum Layout {
        static let iconSize: CGFloat = 22
        static let textSize: CGFloat = 15
        static let spacing: CGFloat = 10
        static let horizontalPadding: CGFloat = 22
        static let verticalPadding: CGFloat = 16
        static let cornerRadius: CGFloat = 14
    }

    /// 消去の進み具合。
    private enum Phase {
        case hidden
        /// 時間が来たら消える。
        case timed(deadline: ContinuousClock.Instant)
        /// マウスが上にあるあいだ止めている。離れたら残りの時間で消える。
        case paused(remaining: Duration)
        /// 消えていく途中。
        case fading
        /// 次の show か hide まで出したまま（上限は `persistentTimeout`）。
        case persistent
    }

    private static let logger = Logger(subsystem: "Funpon", category: "HUD")

    private let panel: NSPanel
    /// 中身の SwiftUI。折り返し後の大きさを測るために、ビューではなくコントローラで持つ。
    private let hosting: NSHostingController<HUDContent>
    private let hoverTracker: HoverTracker
    /// 表示中の消去タイマー。次の表示の前に必ず cancel する。
    private var hideTask: Task<Void, Never>?
    private var phase: Phase = .hidden
    private var presentations = Presentations()
    /// 出すたびに読む、文字サイズの倍率。
    private let textScale: @MainActor () -> CGFloat

    /// - Parameter textScale: 文字サイズの倍率を返す。出すたびに呼ぶので、設定を変えたら次の表示から変わる。
    ///   省くと 1.0。例: `HUD(textScale: { TextSize.current(key: "panelTextSize").scale })`
    public init(textScale: @escaping @MainActor () -> CGFloat = { 1 }) {
        self.textScale = textScale
        panel = NSPanel(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true
        )
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false

        hosting = NSHostingController(rootView: HUDContent(icon: .symbol(""), text: "", scale: 1, onTap: {}))
        hosting.sizingOptions = []
        panel.contentView = hosting.view

        // HUD を出すアプリは前面にいないことが多いので、SwiftUI の onHover ではなく、
        // アプリが前面でなくても届く追跡領域でマウスの出入りを見る。
        hoverTracker = HoverTracker()
        hosting.view.addTrackingArea(
            NSTrackingArea(
                rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                owner: hoverTracker, userInfo: nil
            )
        )
        hoverTracker.onEnter = { [weak self] in self?.pause() }
        hoverTracker.onExit = { [weak self] in self?.resume() }
    }

    /// 結果を出し、duration 後にフェードして消す。duration が nil なら文字数と重さで決める（`duration(for:style:)`）。
    /// マウスが上にあるあいだは消えない。クリックですぐ消える。VoiceOver で読み上げる。
    ///
    /// 返す札は、この表示だけをあとで消すときに `hide(_:)` へ渡す（例: 「⌘Z で戻せます」を、取り消せなくなったときに消す）。
    @discardableResult
    public func show(_ text: String, style: Style, duration: Duration? = nil) -> Presentation {
        let presentation = present(text, icon: .symbol(style.symbolName), ignoresMouse: false)
        announce(text, priority: Self.announcementPriority(for: style))
        scheduleHide(after: duration ?? Self.duration(for: text, style: style))
        // 前の表示の上にマウスを置いたまま次が来たときは、出入りの知らせが来ないので、ここで止める。
        if panel.frame.contains(NSEvent.mouseLocation) {
            pause()
        }
        return presentation
    }

    /// アイコンの名前で出す。`checkmark.circle`、`xmark.circle`、`exclamationmark.triangle` は
    /// 成功、失敗、一部だけ成功として扱う（`Style(symbolName:)`）。
    @discardableResult
    public func show(_ text: String, symbolName: String, duration: Duration? = nil) -> Presentation {
        show(text, style: Style(symbolName: symbolName), duration: duration)
    }

    /// 消えないまま出す。次の show か hide で置き換わる。下にある窓の操作を邪魔しないよう、マウスは素通しする。
    /// 1 秒を超えそうな処理の途中には `showProgress` を使う。
    @discardableResult
    public func showPersistent(_ text: String, symbolName: String) -> Presentation {
        presentPersistent(text, icon: .symbol(symbolName))
    }

    /// 処理中の表示（「「作業」を適用中…」など）。アイコンの代わりに回るインジケータを出す。
    /// 次の show か hide で置き換わる。マウスは素通しする。
    @discardableResult
    public func showProgress(_ text: String) -> Presentation {
        presentPersistent(text, icon: .progress)
    }

    /// すぐに消す。出ていなければ何もしない。
    public func hide() {
        hideTask?.cancel()
        hideTask = nil
        phase = .hidden
        presentations.end()
        panel.orderOut(nil)
    }

    /// presentation の表示がまだ出ているときだけ、すぐに消す。あとから出た別の表示は消さない。
    public func hide(_ presentation: Presentation) {
        guard presentations.isCurrent(presentation) else { return }
        hide()
    }

    /// 可視領域 visible の中で、横は中央、下端は可視領域の高さの 2 割の位置。
    nonisolated public static func origin(for size: CGSize, in visible: CGRect) -> CGPoint {
        CGPoint(x: visible.midX - size.width / 2, y: visible.minY + visible.height * 0.2)
    }

    /// HUD の幅の上限。文言の幅の上限に倍率を掛け、左右の余白を足す。
    nonisolated static func maxWidth(scale: CGFloat) -> CGFloat {
        maxTextWidth * scale + Layout.horizontalPadding * 2
    }

    /// 文字数と重さで決める表示時間。1 秒 + 1 字 0.1 秒を、2〜8 秒に収める（日本語は 1 秒に 7〜10 字ほど読む）。
    /// 失敗と一部だけ成功は 2 秒足し、上限は 10 秒。
    nonisolated public static func duration(for text: String, style: Style = .success) -> Duration {
        let reading = min(max(1000 + 100 * text.count, 2000), 8000)
        let milliseconds = style.needsAttention ? min(reading + 2000, 10000) : reading
        return .milliseconds(milliseconds)
    }

    /// マウスが離れたあと消えるまでの時間。残りが短くても最短 1 秒は出す。
    nonisolated static func resumeDelay(remaining: Duration) -> Duration {
        max(remaining, minimumResumeDelay)
    }

    nonisolated static func announcementPriority(for style: Style) -> NSAccessibilityPriorityLevel {
        style.needsAttention ? .high : .medium
    }

    private func presentPersistent(_ text: String, icon: HUDContent.Icon) -> Presentation {
        let presentation = present(text, icon: icon, ignoresMouse: true)
        announce(text, priority: .medium)
        phase = .persistent
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: Self.persistentTimeout)
            guard !Task.isCancelled else { return }
            Self.logger.warning("消えない HUD が上限の時間を過ぎたので消した。show か hide の呼び忘れ: \(text, privacy: .private(mask: .hash))")
            self?.fadeOut()
        }
        return presentation
    }

    private func present(_ text: String, icon: HUDContent.Icon, ignoresMouse: Bool) -> Presentation {
        hideTask?.cancel()
        hideTask = nil

        let scale = textScale()
        hosting.rootView = HUDContent(icon: icon, text: text, scale: scale) { [weak self] in self?.hide() }
        panel.ignoresMouseEvents = ignoresMouse

        let size = hosting.sizeThatFits(in: CGSize(width: Self.maxWidth(scale: scale), height: .greatestFiniteMagnitude))
        let visible = NSScreen.underMouse?.visibleFrame ?? .zero
        panel.setFrame(CGRect(origin: Self.origin(for: size, in: visible), size: size), display: true)
        // フェードの途中で次を出したときも、すぐ見えるようにする。
        panel.alphaValue = 1
        panel.orderFrontRegardless()
        return presentations.begin()
    }

    /// VoiceOver に文言を読み上げさせる。HUD は前面に出ないので、知らせないと読まれない。
    private func announce(_ text: String, priority: NSAccessibilityPriorityLevel) {
        NSAccessibility.post(
            element: NSApplication.shared,
            notification: .announcementRequested,
            userInfo: [.announcement: text, .priority: priority.rawValue]
        )
    }

    private func scheduleHide(after duration: Duration) {
        hideTask?.cancel()
        phase = .timed(deadline: .now + duration)
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self?.fadeOut()
        }
    }

    /// マウスが載ったら消去を止める。消えていく途中なら不透明に戻す。
    private func pause() {
        switch phase {
        case .timed(let deadline):
            hideTask?.cancel()
            hideTask = nil
            phase = .paused(remaining: max(deadline - .now, .zero))
        case .fading:
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0
                panel.alphaValue = 1
            }
            phase = .paused(remaining: .zero)
        case .hidden, .paused, .persistent:
            break
        }
    }

    /// マウスが離れたら、残りの時間（最短 1 秒）で消す。
    private func resume() {
        guard case .paused(let remaining) = phase else { return }
        scheduleHide(after: Self.resumeDelay(remaining: remaining))
    }

    /// フェードしてから隠す。途中で次の表示やマウスが来たら隠さない。
    private func fadeOut() {
        hideTask = nil
        phase = .fading
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.fadeDuration
            panel.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            Task { @MainActor in
                guard let self, case .fading = self.phase else { return }
                self.phase = .hidden
                self.presentations.end()
                self.panel.orderOut(nil)
            }
        }
    }
}

/// 追跡領域の持ち主。マウスの出入りを閉包に渡す。
private final class HoverTracker: NSResponder {
    var onEnter: () -> Void = {}
    var onExit: () -> Void = {}

    override func mouseEntered(with event: NSEvent) { onEnter() }
    override func mouseExited(with event: NSEvent) { onExit() }
}

/// HUD の中身。角丸の素材の上にアイコンと文言を置き、タップで閉じる。
struct HUDContent: View {
    enum Icon {
        case symbol(String)
        /// 処理中。回るインジケータ。
        case progress
    }

    let icon: Icon
    let text: String
    /// 文字サイズの倍率。アイコンと文言に掛ける。余白と角丸には掛けない。
    let scale: CGFloat
    let onTap: () -> Void

    var body: some View {
        HStack(spacing: HUD.Layout.spacing) {
            Group {
                switch icon {
                case .symbol(let name):
                    Image(systemName: name)
                        .font(.system(size: HUD.Layout.iconSize * scale))
                case .progress:
                    ProgressView()
                        .controlSize(.small)
                        .frame(width: HUD.Layout.iconSize * scale, height: HUD.Layout.iconSize * scale)
                }
            }
            .accessibilityHidden(true)
            Text(text)
                .font(.system(size: HUD.Layout.textSize * scale, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, HUD.Layout.horizontalPadding)
        .padding(.vertical, HUD.Layout.verticalPadding)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: HUD.Layout.cornerRadius))
        .contentShape(RoundedRectangle(cornerRadius: HUD.Layout.cornerRadius))
        .onTapGesture(perform: onTap)
    }
}
