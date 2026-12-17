import Foundation

@main
struct Check {
    static func main() throws {
        var checks = 0
        func check(_ ok: Bool, line: Int = #line) {
            precondition(ok, "Failed at line \(line)")
            checks += 1
        }
        func close(_ a: Double, _ b: Double, line: Int = #line) {
            check(abs(a - b) < 1e-8, line: line)
        }
        var meter = Meter()
        check(meter.reading == nil)
        for angle in stride(from: -180.0, through: 180, by: 0.5) {
            meter.update(.edge(angle), dt: 10)
            let r = meter.reading!
            close(abs(r.angle), abs(angle.remainder(dividingBy: 180)))
            close(abs(r.error), abs(angle.remainder(dividingBy: 90)))
            check(!r.flat)
        }
        for angle in [-40.0, -0.13, 0.0, 45, 89] {
            meter.pin = angle
            meter.update(.edge(angle + 180), dt: 10)
            close(meter.reading!.error, 0)
        }
        meter.pin = nil
        meter.update(.init(x: 0, y: -cos(2 * .pi / 180), z: sin(2 * .pi / 180)), dt: 10)
        close(abs(meter.reading!.error), 2)
        meter.update(.edge(-1.2), dt: 10)
        meter.calibrate()
        close(meter.reading!.angle, 0)
        meter.update(.edge(4.5), dt: 10)
        close(meter.reading!.angle, 5.7)
        meter.update(.edge(30), dt: 10)
        check(!meter.canZero)
        meter.update(.init(x:0, y:0, z:-1), dt: 10)
        check(meter.reading!.flat)
        close(meter.reading!.angle, 0)
        meter.update(.init(x: sin(.pi / 60), y:0, z: -cos(.pi / 60)), dt: 10)
        close(meter.reading!.angle, 3)
        meter.calibrate()
        close(meter.reading!.angle, 0)
        func cue(_ error: Double) -> Cue { Cue(error: error, tolerance: 0.1) }
        check(cue(10.01) == .quiet)
        check(cue(-10) == .approach(high: false, fast: false))
        check(cue(5.01) == .approach(high: true, fast: false))
        check(cue(5) == .approach(high: true, fast: true))
        check(cue(-0.11) == .approach(high: false, fast: true))
        check(cue(0.1) == .aligned && cue(-0.1) == .aligned)
        for error in [2.0, -7.0, 0, -2] {
            let sound = cue(error)
            let cycle = sound.cycle()
            check(abs(Double(cycle.count) / Double(Cue.sampleRate) - sound.period) < 0.00002)
            check(cycle.allSatisfy { abs($0) <= 1 } && cycle.contains { abs($0) > 0.05 })
            check(cycle.last == 0)
        }
        let demo = Cue.preview()
        check(demo.prefix(4) == Data("RIFF".utf8))
        try demo.write(to: URL(fileURLWithPath: "Preview/level.wav"))
        print("Passed \(checks) checks")
    }
}
