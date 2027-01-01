import Testing
@testable import Funpon

struct GestureHoldDelayTests {
    @Test func 選べる値は200ミリ秒から1秒まで100ミリ秒きざみ() {
        #expect(GestureHoldDelay.choices == [200, 300, 400, 500, 600, 700, 800, 900, 1000].map { .milliseconds($0) })
        #expect(GestureHoldDelay.default == .milliseconds(300))
    }

    @Test(arguments: [
        (0.3, 300), (0.34, 300), (0.36, 400), (1.0, 1000), (0.0, 200), (-5.0, 200), (30.0, 1000),
        (1e300, 1000), (Double.infinity, 1000), (-Double.infinity, 200), (Double.nan, 300),
    ])
    func 保存した秒数はいちばん近い選べる値にする(seconds: Double, milliseconds: Int) {
        #expect(GestureHoldDelay.clamped(seconds) == .milliseconds(milliseconds))
    }

    @Test func 表示は小数1桁の秒() {
        #expect(GestureHoldDelay.label(.milliseconds(300)) == "0.3 秒")
        #expect(GestureHoldDelay.label(.seconds(1)) == "1.0 秒")
    }
}
