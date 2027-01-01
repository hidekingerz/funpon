import CoreGraphics
import Dispatch
import Funpon

/// マウスの動きを、ログインセッション全体で監視する。
///
/// 読み取りの決まりはすべて `GestureTracker` にある。ここは、イベントを入力に訳し、返ってきた効果を実行するだけ。
/// 右ボタンの押下を預かるので、どの道を通って止まっても、預かった押下は送り直すか捨てるかして、残さない。
/// アプリへの知らせは、tap のコールバックを返したあとに main で呼ぶ。
@MainActor
public final class GestureMonitor {
    public enum StartError: Error, Equatable { case tapUnavailable }

    /// 送り直したイベントに付ける印（eventSourceUserData）。すべての funpon の tap が素通しにする。
    public static let replayMarker: Int64 = 0x66756E706F6E  // "funpon"

    public var onProgress: (@MainActor ([GestureDirection]) -> Void)?
    public var onGesture: (@MainActor (GestureEvent) -> Void)?
    public var onEnded: (@MainActor () -> Void)?
    /// tap が死んで、再開もできなかった（権限を外された）。監視は自分で止まったあとに呼ぶ。
    public var onStopped: (@MainActor () -> Void)?

    /// `start` が済んでから、`stop` するか tap が死ぬまで true。`pause` では変わらない。
    public private(set) var isRunning = false

    private let system: any GestureMonitorSystem
    private var pauseReasons = GesturePauseReasons()
    private var tap: (any GestureTap)?
    private var trigger = GestureTrigger.rightButton
    private var tracker = GestureTracker(trigger: .rightButton)
    private var excludedBundleIDs: Set<String> = []
    private var holdDelay = GestureTracker.holdFallback
    /// 前面のアプリ。コールバックの中で問い合わせないよう、替わるたびに覚えておく。
    private var frontmostBundleID: String?
    private var stopObservingActivation: (@MainActor () -> Void)?
    /// 預かっている押下の写し。
    private var heldPress: CGEvent?
    private var holdGeneration = HoldTimerGeneration()
    private var cancelScheduledHold: (@MainActor () -> Void)?

    public convenience init() {
        self.init(system: LiveGestureMonitorSystem())
    }

    init(system: any GestureMonitorSystem) {
        self.system = system
    }

    isolated deinit {
        stop()
    }

    /// 動いていたら、止めてから始め直す。権限は聞かない。tap を作れなければ投げる。
    /// `holdDelay` は、右ボタンを動かさずに押し続けたとき、預かるのをやめるまでの時間。変えるときは始め直す。
    /// `GestureHoldDelay.choices` の範囲の外は、近いほうの端にする（0 以下では、どの押下も素通しになる）。
    public func start(
        trigger: GestureTrigger, excludedBundleIDs: Set<String>, holdDelay: Duration = GestureTracker.holdFallback
    ) throws(StartError) {
        stop()
        self.trigger = trigger
        self.excludedBundleIDs = excludedBundleIDs
        let choices = GestureHoldDelay.choices
        self.holdDelay = min(max(holdDelay, choices[0]), choices[choices.count - 1])
        tracker = GestureTracker(trigger: trigger)

        let isPaused = pauseReasons.isPaused
        guard let tap = system.makeTap(
            eventTypes: Self.eventTypes(for: trigger), options: Self.tapOptions(for: trigger), enabled: !isPaused,
            handler: { [weak self] type, event in self?.handle(type, event) ?? false })
        else { throw .tapUnavailable }
        guard isPaused || tap.isEnabled else {
            tap.invalidate()
            throw .tapUnavailable
        }
        self.tap = tap
        stopObservingActivation = system.observeActivation { [weak self] in self?.frontmostBundleID = $0 }
        frontmostBundleID = system.frontmostBundleID()
        isRunning = true
    }

    /// 止める理由は残る。次に `start` したときも、理由があれば止まったまま始まる。
    public func stop() {
        guard let tap else { return }
        feed(.pause)
        tap.invalidate()
        self.tap = nil
        stopObservingActivation?()
        stopObservingActivation = nil
        isRunning = false
    }

    public func pause(_ reason: GesturePauseReason) {
        guard pauseReasons.insert(reason), let tap else { return }
        feed(.pause)
        tap.setEnabled(false)
    }

    public func resume(_ reason: GesturePauseReason) {
        guard pauseReasons.remove(reason) else { return }
        enableOrStop()
    }

    /// tap を有効にする。できなければ、止まって知らせる。
    private func enableOrStop() {
        guard let tap else { return }
        tap.setEnabled(true)
        guard !tap.isEnabled else { return }
        stop()
        notify(onStopped)
    }

    // MARK: - イベント

    /// tap のコールバックの中身。ここで待つことをしない。預かるなら true。
    private func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        // OS からの知らせには、中身のあるイベントが付いてこない。event に触る前に分ける。
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            tapWasDisabled()
            return false
        }
        guard event.getIntegerValueField(.eventSourceUserData) != Self.replayMarker else { return false }
        // 止める前に並んでいたイベントが、あとから届くことがある。
        guard tap != nil, !pauseReasons.isPaused,
              let input = Self.input(
                  for: type, flags: event.flags, location: event.location,
                  isUserScroll: type == .scrollWheel && Self.isUserScroll(event), trigger: trigger)
        else { return false }

        let isExcluded = Self.isExcludedStart(input, frontmost: frontmostBundleID, excluded: excludedBundleIDs)
        let swallow: Bool
        if case .rightDown = input {
            swallow = handlePress(input, event, isExcluded: isExcluded)
        } else if isExcluded {
            swallow = false
        } else {
            swallow = feed(input, event: event)
        }
        // 修飾キーのときは、tap の種類がどちらでも、必ずそのまま返す。
        return swallow && !trigger.isModifier
    }

    private func handlePress(_ input: GestureTracker.Input, _ event: CGEvent, isExcluded: Bool) -> Bool {
        // 写しを作れないなら送り直せないので、預からない。
        guard !isExcluded, let copy = event.copy() else {
            // この押下はそのまま流れる。前の押下の解放を取り逃していたら、古いほうは捨てる。
            heldPress = nil
            feed(.pause)
            return false
        }
        let swallow = feed(input)
        // 始め直しの効果（.ended）は古い押下を捨てる。新しい押下は、そのあとに覚える。
        heldPress = swallow ? copy : nil
        return swallow
    }

    /// OS に止められた。止まっているあいだに解放を取り逃したかもしれないので、再開できるかにかかわらず、先に預かりを片付ける。
    private func tapWasDisabled() {
        feed(.pause)
        // 自分で止めたときにも届く。理由が残っているあいだは再開しない。
        guard !pauseReasons.isPaused else { return }
        enableOrStop()
    }

    // MARK: - 効果

    /// tracker に入れて、効果を実行する。預かるなら true。
    @discardableResult
    private func feed(_ input: GestureTracker.Input, event: CGEvent? = nil) -> Bool {
        let output = tracker.handle(input)
        for effect in output.effects {
            switch effect {
            case .startHoldTimer:
                startHoldTimer()
            case .cancelHoldTimer:
                cancelHoldTimer()
            case .replayPress:
                replayPress()
            case .replayClick:
                replayClick(release: event)
            case .progress(let directions):
                notify(onProgress, directions)
            case .recognized(let gesture):
                heldPress = nil
                notify(onGesture, gesture)
            case .ended:
                heldPress = nil
                notify(onEnded)
            }
        }
        return output.swallow
    }

    private func startHoldTimer() {
        cancelHoldTimer()
        let generation = holdGeneration.start()
        cancelScheduledHold = system.schedule(after: holdDelay) { [weak self] in
            self?.holdTimerFired(generation)
        }
    }

    private func cancelHoldTimer() {
        holdGeneration.cancel()
        cancelScheduledHold?()
        cancelScheduledHold = nil
    }

    private func holdTimerFired(_ generation: Int) {
        guard holdGeneration.fire(generation) else { return }
        cancelScheduledHold = nil
        feed(.holdElapsed)
    }

    /// 預かった押下を送り直す。もう離れていたら、対になる解放も送る。
    private func replayPress() {
        guard let press = heldPress else { return }
        heldPress = nil
        if system.isRightButtonDown {
            post(press)
        } else {
            postClick(press, release: Self.release(matching: press))
        }
    }

    /// 預かった押下と、いまの解放を送り直す。
    private func replayClick(release: CGEvent?) {
        guard let press = heldPress else { return }
        heldPress = nil
        postClick(press, release: release?.copy() ?? Self.release(matching: press))
    }

    /// 解放を用意できないなら、押下も送らない。押したままにするより、クリックを失うほうがよい。
    private func postClick(_ press: CGEvent, release: CGEvent?) {
        guard let release else { return }
        post(press)
        post(release)
    }

    private func post(_ event: CGEvent) {
        event.setIntegerValueField(.eventSourceUserData, value: Self.replayMarker)
        system.post(event)
    }

    private static func release(matching press: CGEvent) -> CGEvent? {
        guard let release = CGEvent(
            mouseEventSource: nil, mouseType: .rightMouseUp, mouseCursorPosition: press.location, mouseButton: .right)
        else { return nil }
        release.flags = press.flags
        for field in [CGEventField.mouseEventNumber, .mouseEventClickState] {
            release.setIntegerValueField(field, value: press.getIntegerValueField(field))
        }
        return release
    }

    // アプリのコードを tap のコールバックの中で動かさない。
    private func notify(_ callback: (@MainActor () -> Void)?) {
        guard let callback else { return }
        DispatchQueue.main.async { callback() }
    }

    private func notify<Value: Sendable>(_ callback: (@MainActor (Value) -> Void)?, _ value: Value) {
        guard let callback else { return }
        DispatchQueue.main.async { callback(value) }
    }

    // MARK: - テストから見る

    var isHoldingPress: Bool { heldPress != nil }
    var hasHoldTimer: Bool { cancelScheduledHold != nil }

    static func eventTypes(for trigger: GestureTrigger) -> [CGEventType] {
        trigger.isModifier
            ? [.flagsChanged, .keyDown, .mouseMoved, .leftMouseDown, .rightMouseDown, .otherMouseDown,
               .scrollWheel]
            : [.rightMouseDown, .rightMouseUp, .rightMouseDragged]
    }

    /// 修飾キーは聞くだけでよい。tap の種類を決めるのはここだけ。
    static func tapOptions(for trigger: GestureTrigger) -> CGEventTapOptions {
        trigger.isModifier ? .listenOnly : .defaultTap
    }

    static func modifiers(from flags: CGEventFlags, trigger: GestureTrigger) -> GestureTracker.Modifiers {
        let pressed = flags.intersection([.maskControl, .maskAlternate, .maskShift, .maskCommand])
        if pressed.isEmpty { return .none }
        let only: CGEventFlags? = switch trigger {
        case .rightButton: nil
        case .control: .maskControl
        case .option: .maskAlternate
        case .command: .maskCommand
        }
        return pressed == only ? .triggerOnly : .other
    }

    /// 使う人が自分でスクロールしているか。トラックパッドは、指が触れただけ、離れただけでも、
    /// 量が 0 の scrollWheel を送り、はじいたあとは慣性でも送り続ける。どちらも数えない。
    static func isUserScroll(_ event: CGEvent) -> Bool {
        guard event.getIntegerValueField(.scrollWheelEventMomentumPhase) == 0 else { return false }
        // どれか一つでも 0 でなければよい。ホイールのマウスは、行の量で届く。
        let deltas: [CGEventField] = [
            .scrollWheelEventDeltaAxis1, .scrollWheelEventDeltaAxis2,
            .scrollWheelEventFixedPtDeltaAxis1, .scrollWheelEventFixedPtDeltaAxis2,
            .scrollWheelEventPointDeltaAxis1, .scrollWheelEventPointDeltaAxis2,
        ]
        return deltas.contains { event.getIntegerValueField($0) != 0 }
    }

    /// イベントを tracker の入力に訳す。きっかけに関わらないイベントは nil。
    /// `isUserScroll` は、scrollWheel のときだけ見る。
    static func input(
        for type: CGEventType, flags: CGEventFlags, location: CGPoint, isUserScroll: Bool = false,
        trigger: GestureTrigger
    ) -> GestureTracker.Input? {
        switch (trigger.isModifier, type) {
        case (false, .rightMouseDown): .rightDown(location)
        case (false, .rightMouseDragged): .rightDragged(location)
        case (false, .rightMouseUp): .rightUp(location)
        case (true, .flagsChanged): .modifiers(modifiers(from: flags, trigger: trigger), at: location)
        case (true, .mouseMoved): .moved(location)
        case (true, .keyDown): .keyDown
        case (true, .leftMouseDown), (true, .rightMouseDown), (true, .otherMouseDown): .mouseDown
        case (true, .scrollWheel): isUserScroll ? .mouseDown : nil
        default: nil
        }
    }

    /// 除外したアプリが前面にあるときの、きっかけが始まる入力か。始まったあとの入力は、終わりまで tracker に渡す。
    static func isExcludedStart(_ input: GestureTracker.Input, frontmost: String?, excluded: Set<String>) -> Bool {
        switch input {
        case .rightDown, .modifiers(.triggerOnly, _): frontmost.map(excluded.contains) ?? false
        default: false
        }
    }
}

/// 長押しのタイマーの世代。取り消す前に並んでいた知らせが、次の押下に届かないようにする。
struct HoldTimerGeneration {
    private var latest = 0
    private var isPending = false

    mutating func start() -> Int {
        latest += 1
        isPending = true
        return latest
    }

    mutating func cancel() {
        isPending = false
    }

    /// いま待っている世代なら true。一度だけ。
    mutating func fire(_ generation: Int) -> Bool {
        guard isPending, generation == latest else { return false }
        isPending = false
        return true
    }
}
