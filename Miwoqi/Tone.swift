import Foundation

enum Cue: Hashable {
    case quiet, approach(high: Bool, fast: Bool), aligned

    init(error: Double, tolerance: Double) {
        if abs(error) <= tolerance { self = .aligned }
        else if abs(error) <= 10 { self = .approach(high: error > 0, fast: abs(error) <= 5) }
        else { self = .quiet }
    }

    var period: Double {
        switch self {
        case .quiet: return .infinity
        case .aligned: return 2
        case let .approach(_, fast): return fast ? 0.125 : 0.25
        }
    }

    // A short piezo burst with a resonant tail. Keep audio independent of the sensor rate.
    static let sampleRate = 44100
    func samples() -> [Float] {
        let rate = Self.sampleRate
        func burst(_ time: Double, _ frequency: Double, _ isBell: Bool) -> Double {
            guard time >= 0 else { return 0 }
            let phase = 2 * Double.pi * frequency * time
            let attack = min(1, time / 0.0015)
            if isBell {
                let decay = max(0, time - 0.123)
                let harmonics = 0.19 * sin(2 * phase) + 0.32 * sin(3 * phase) + 0.065 * sin(4 * phase)
                return 0.32 * attack * exp(-decay * 32) * (sin(phase) + harmonics * exp(-decay * 33))
            }
            return 0.18 * attack * exp(-time * 84) * (sin(phase) + 0.12 * sin(phase * 2))
        }
        switch self {
        case .quiet: return []
        case .aligned:
            return (0 ..< rate * 7 / 10).map {
                let t = Double($0) / Double(rate)
                return Float(burst(t, 1567, true) + burst(t - 0.30, 1567, true))
            }
        case let .approach(high, _):
            return (0 ..< rate / 12).map { Float(burst(Double($0) / Double(rate), high ? 3495 : 2793, false)) }
        }
    }

    static func wav(_ samples: [Float]) -> Data {
        var data = Data()
        func tag(_ s: String) { data.append(contentsOf: s.utf8) }
        func write<T: FixedWidthInteger>(_ value: T) {
            withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
        }
        let size = UInt32(samples.count * 2)
        tag("RIFF"); write(size + 36); tag("WAVEfmt "); write(UInt32(16))
        write(UInt16(1)); write(UInt16(1)); write(UInt32(sampleRate)); write(UInt32(sampleRate * 2))
        write(UInt16(2)); write(UInt16(16)); tag("data"); write(size)
        for sample in samples { write(Int16(max(-1, min(1, sample)) * 32767)) }
        return data
    }

    func cycle() -> [Float] {
        guard self != .quiet else { return [] }
        let tone = samples()
        let length = Int((period * Double(Self.sampleRate)).rounded())
        return tone + Array(repeating: 0, count: length - tone.count)
    }

    static func preview() -> Data {
        var pcm = [Float]()
        func append(_ cue: Cue, count: Int) {
            let cycle = cue.cycle()
            for _ in 0..<count { pcm += cycle }
        }
        append(.approach(high: false, fast: false), count: 4)
        append(.approach(high: false, fast: true), count: 12)
        append(.aligned, count: 2)
        append(.approach(high: true, fast: true), count: 8)
        pcm += Cue.aligned.samples()
        return wav(pcm)
    }
}
