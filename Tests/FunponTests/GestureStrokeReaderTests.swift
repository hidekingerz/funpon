import Foundation
import Testing
@testable import Funpon

// #expect は引数を書き換えられないので、add の結果は先に取り出す。
struct GestureStrokeReaderTests {
    @Test func yが増えると下_減ると上() {
        var reader = GestureStrokeReader(start: .zero, thresholds: .rightButton)
        let added1 = reader.add(CGPoint(x: 0, y: 24))
        #expect(added1)
        #expect(reader.directions == [.down])
        let added2 = reader.add(CGPoint(x: 0, y: 0))
        #expect(added2)
        #expect(reader.directions == [.down, .up])
    }

    @Test func しきい値に届かなければ読まない() {
        var reader = GestureStrokeReader(start: .zero, thresholds: .rightButton)
        let added1 = reader.add(CGPoint(x: 23, y: 0))
        #expect(!added1)
        #expect(reader.directions.isEmpty && reader.gesture == nil)
    }

    @Test func 同じ方向は続けて足さない() {
        var reader = GestureStrokeReader(start: .zero, thresholds: .rightButton)
        _ = reader.add(CGPoint(x: 30, y: 0)); _ = reader.add(CGPoint(x: 60, y: 0))
        #expect(reader.directions == [.right])
    }

    @Test func 同じ方向でも基準点は移す() {
        var reader = GestureStrokeReader(start: .zero, thresholds: .rightButton)
        let added1 = reader.add(CGPoint(x: 30, y: 0))
        #expect(added1)
        let added2 = reader.add(CGPoint(x: 60, y: 0))
        #expect(!added2)
        // 基準点が (60, 0) に移っていれば、(36, 0) で左の 1 画になる。
        let added3 = reader.add(CGPoint(x: 36, y: 0))
        #expect(added3)
        #expect(reader.directions == [.right, .left])
    }

    @Test func 横と縦が同じなら横() {
        var reader = GestureStrokeReader(start: .zero, thresholds: .rightButton)
        let added1 = reader.add(CGPoint(x: -24, y: 24))
        #expect(added1)
        #expect(reader.directions == [.left])
    }

    @Test func 修飾キーは最初の1画だけ遠い() {
        var reader = GestureStrokeReader(start: .zero, thresholds: .modifier)
        let added1 = reader.add(CGPoint(x: 59, y: 0))
        #expect(!added1)
        let added2 = reader.add(CGPoint(x: 60, y: 0))
        #expect(added2)
        let added3 = reader.add(CGPoint(x: 60, y: 30))
        #expect(added3)
        #expect(reader.gesture?.text == "→↓")
    }

    @Test func マイナスの座標でも向きを取り違えない() {
        var reader = GestureStrokeReader(start: CGPoint(x: -1000, y: -500), thresholds: .rightButton)
        let added1 = reader.add(CGPoint(x: -1030, y: -500))
        #expect(added1)
        let added2 = reader.add(CGPoint(x: -1030, y: -530))
        #expect(added2)
        #expect(reader.directions == [.left, .up])
    }

    @Test func 五画以上はGestureにならない() {
        var reader = GestureStrokeReader(start: .zero, thresholds: .rightButton)
        for point in [CGPoint(x: 30, y: 0), CGPoint(x: 30, y: 30), CGPoint(x: 0, y: 30), .zero, CGPoint(x: 30, y: 0)] {
            _ = reader.add(point)
        }
        #expect(reader.directions.count == 5 && reader.gesture == nil)
    }
}
