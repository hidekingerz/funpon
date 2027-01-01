/// 監視を止める理由。アプリが名前を付ける（記録中、設定を開いている、など）。
public struct GesturePauseReason: Hashable, Sendable, ExpressibleByStringLiteral {
    private let name: String

    public init(stringLiteral value: String) {
        name = value
    }
}

/// 止める理由の集まり。一つでも残っていれば止まっている。
struct GesturePauseReasons {
    private var reasons: Set<GesturePauseReason> = []

    var isPaused: Bool { !reasons.isEmpty }

    /// 止まっていなかったのが止まったら true。
    mutating func insert(_ reason: GesturePauseReason) -> Bool {
        let wasPaused = isPaused
        reasons.insert(reason)
        return !wasPaused
    }

    /// 止まっていたのが動けるようになったら true。
    mutating func remove(_ reason: GesturePauseReason) -> Bool {
        let wasPaused = isPaused
        reasons.remove(reason)
        return wasPaused && !isPaused
    }
}
