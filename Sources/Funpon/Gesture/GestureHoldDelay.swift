import Foundation

/// 右ボタンを動かさずに押し続けたとき、預かるのをやめるまでの時間として選べる値。アプリは値を自分で保存する。
public enum GestureHoldDelay {
    /// 初期値。
    public static let `default`: Duration = GestureTracker.holdFallback

    /// 選べる値。0.2〜1.0 秒、0.1 秒きざみ。
    public static let choices: [Duration] = (2...10).map { .milliseconds($0 * 100) }

    /// 保存してあった秒数を、いちばん近い選べる値にする。範囲の外は近いほうの端、NaN は初期値。
    public static func clamped(_ seconds: Double) -> Duration {
        guard !seconds.isNaN else { return `default` }
        // 大きすぎる値や無限大を Int にしないよう、先に範囲へ寄せる。
        let bounded = min(max(seconds, 0.2), 1.0)
        return .milliseconds(Int((bounded * 10).rounded()) * 100)
    }

    /// 「0.3 秒」の形の表示。
    public static func label(_ delay: Duration) -> String {
        String(format: "%.1f 秒", delay / .seconds(1))
    }
}
