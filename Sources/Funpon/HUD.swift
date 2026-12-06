import AppKit
import SwiftUI

/// 操作の結果を、マウスのある画面の下寄りに短く出す HUD。
///
/// 前面のアプリを奪わないよう、非アクティブ化パネルで出す。`.canJoinAllSpaces` なので、表示中にデスクトップを
/// 切り替えてもどの空間（フルスクリーン空間を含む）でも見えたままになる。`.transient` は Mission Control / Exposé に
/// 関するもので、そこでは HUD を窓として扱わない。続けて出すと前の表示を置き換える。
@MainActor
public final class HUD {
    /// 1 行に収める文言の幅の上限。これを超える文は折り返す。
    nonisolated static let maxTextWidth: CGFloat = 520
    /// 消えるときのフェードの長さ（秒）。
    nonisolated static let fadeDuration: TimeInterval = 0.3

    /// 中身の寸法。
    enum Layout {
        static let iconSize: CGFloat = 22
        static let textSize: CGFloat = 15
        static let spacing: CGFloat = 10
        static let horizontalPadding: CGFloat = 22
        static let verticalPadding: CGFloat = 16
        static let cornerRadius: CGFloat = 14
    }

    private let panel: NSPanel
    /// 中身の SwiftUI。折り返し後の大きさを測るために、ビューではなくコントローラで持つ。
    private let hosting: NSHostingController<HUDContent>
    /// 表示中の消去タイマー。次の表示の前に必ず cancel する。
    private var hideTask: Task<Void, Never>?

    public init() {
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

        hosting = NSHostingController(rootView: HUDContent(symbolName: "", text: "", onTap: {}))
        hosting.sizingOptions = []
        panel.contentView = hosting.view
    }

    /// アイコンと text を出し、duration 後にフェードして消す。duration が nil なら文字数で決める（`duration(for:)`）。
    /// 前の表示が残っていればその消去タイマーを cancel してから出す。クリックですぐ消える。
    public func show(_ text: String, symbolName: String, duration: Duration? = nil) {
        present(text, symbolName: symbolName, ignoresMouse: false)
        let duration = duration ?? Self.duration(for: text)
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self?.fadeOut()
        }
    }

    /// 消えないまま出す（「適用中…」など）。次の show か hide で置き換わる。
    /// 下にある窓の操作を邪魔しないよう、マウスは素通しする。
    public func showPersistent(_ text: String, symbolName: String) {
        present(text, symbolName: symbolName, ignoresMouse: true)
    }

    /// すぐに消す。出ていなければ何もしない。
    public func hide() {
        hideTask?.cancel()
        hideTask = nil
        panel.orderOut(nil)
    }

    /// 可視領域 visible の中で、横は中央、下端は可視領域の高さの 2 割の位置。
    nonisolated public static func origin(for size: CGSize, in visible: CGRect) -> CGPoint {
        CGPoint(x: visible.midX - size.width / 2, y: visible.minY + visible.height * 0.2)
    }

    /// 文字数で決める表示時間。40 字まで 2 秒、以後 20 字ごとに 0.5 秒足し、上限 4 秒。
    nonisolated public static func duration(for text: String) -> Duration {
        let extraSteps = max(0, (text.count - 40 + 19) / 20)
        return .milliseconds(min(2000 + 500 * extraSteps, 4000))
    }

    private func present(_ text: String, symbolName: String, ignoresMouse: Bool) {
        hideTask?.cancel()
        hideTask = nil

        hosting.rootView = HUDContent(symbolName: symbolName, text: text) { [weak self] in self?.hide() }
        panel.ignoresMouseEvents = ignoresMouse

        let size = hosting.sizeThatFits(
            in: CGSize(width: Self.maxTextWidth + Layout.horizontalPadding * 2, height: .greatestFiniteMagnitude)
        )
        let visible = NSScreen.underMouse?.visibleFrame ?? .zero
        panel.setFrame(CGRect(origin: Self.origin(for: size, in: visible), size: size), display: true)
        // フェードの途中で次を出したときも、すぐ見えるようにする。
        panel.alphaValue = 1
        panel.orderFrontRegardless()
    }

    /// フェードしてから隠す。途中で次の表示が来たら（不透明に戻っていたら）隠さない。
    private func fadeOut() {
        hideTask = nil
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.fadeDuration
            panel.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            Task { @MainActor in
                guard let self, self.panel.alphaValue == 0 else { return }
                self.panel.orderOut(nil)
            }
        }
    }
}

/// HUD の中身。角丸の素材の上にアイコンと文言を置き、タップで閉じる。
private struct HUDContent: View {
    let symbolName: String
    let text: String
    let onTap: () -> Void

    var body: some View {
        HStack(spacing: HUD.Layout.spacing) {
            Image(systemName: symbolName)
                .font(.system(size: HUD.Layout.iconSize))
            Text(text)
                .font(.system(size: HUD.Layout.textSize, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, HUD.Layout.horizontalPadding)
        .padding(.vertical, HUD.Layout.verticalPadding)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: HUD.Layout.cornerRadius))
        .contentShape(RoundedRectangle(cornerRadius: HUD.Layout.cornerRadius))
        .onTapGesture(perform: onTap)
    }
}
