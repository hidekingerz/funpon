import Foundation

/// ポインタの軌跡を、向きの並びに読み替える。
public struct GestureStrokeReader: Sendable {
    /// 1 画と認めるまでの距離。
    public struct Thresholds: Equatable, Sendable {
        public var firstDistance: CGFloat
        public var nextDistance: CGFloat

        public init(firstDistance: CGFloat, nextDistance: CGFloat) {
            self.firstDistance = firstDistance
            self.nextDistance = nextDistance
        }

        public static let rightButton = Thresholds(firstDistance: 24, nextDistance: 24)
        /// 修飾キーは、ふつうのポインタ移動と区別するため、最初の 1 画を長くする。
        public static let modifier = Thresholds(firstDistance: 60, nextDistance: 30)
    }

    private let thresholds: Thresholds
    /// 次の 1 画を測り始める点。
    private var anchor: CGPoint
    /// 読めた方向。5 画以上になってもそのまま積む。
    public private(set) var directions: [GestureDirection] = []

    public init(start: CGPoint, thresholds: Thresholds) {
        self.anchor = start
        self.thresholds = thresholds
    }

    /// 点を足す。方向が増えたら true。
    public mutating func add(_ point: CGPoint) -> Bool {
        let dx = point.x - anchor.x
        let dy = point.y - anchor.y
        let distance = directions.isEmpty ? thresholds.firstDistance : thresholds.nextDistance
        guard max(abs(dx), abs(dy)) >= distance else { return false }

        anchor = point
        // 横と縦が同じなら横。
        let direction: GestureDirection = if abs(dx) >= abs(dy) {
            dx > 0 ? .right : .left
        } else {
            dy > 0 ? .down : .up
        }
        guard direction != directions.last else { return false }
        directions.append(direction)
        return true
    }

    /// 1〜4 画なら Gesture。それ以外は nil。
    public var gesture: Gesture? { Gesture(directions) }
}
