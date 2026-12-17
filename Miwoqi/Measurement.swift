import Foundation

struct Gravity: Equatable {
    var x, y, z: Double

    static func edge(_ degrees: Double) -> Self {
        let radians = degrees * .pi / 180
        return Self(x: cos(radians), y: -sin(radians), z: 0)
    }

    func filtered(toward next: Self, dt: Double) -> Self {
        let jump = hypot(hypot(x - next.x, y - next.y), z - next.z)
        if jump > 0.5 { return next }
        let k = 1 - exp(-dt / (jump > 0.02 ? 0.030 : 0.085))
        return Self(x: x + k * (next.x - x), y: y + k * (next.y - y), z: z + k * (next.z - z))
    }
}

struct Reading: Equatable {
    let angle, target, error: Double
    var flat = false
    var pinned = false
    var dx = 0.0
    var dy = 0.0

    static func edge(_ angle: Double, pin: Double? = nil) -> Self {
        let target = pin ?? (angle / 90).rounded() * 90
        // A straight edge has the same slope when its ends are interchanged.
        let error = (angle - target).remainder(dividingBy: 180)
        return Self(angle: angle.remainder(dividingBy: 180), target: target, error: error, pinned: pin != nil)
    }

    static func plane(_ g: Gravity, zeroX: Double, zeroY: Double) -> Self {
        let slopeX = atan2(g.x, abs(g.z)) - zeroX
        let slopeY = atan2(g.y, abs(g.z)) - zeroY
        let degrees = atan(hypot(tan(slopeX), tan(slopeY))) * 180 / .pi
        return Self(angle: degrees, target: 0, error: degrees, flat: true,
                    dx: slopeX * 180 / .pi, dy: slopeY * 180 / .pi)
    }
}

struct Meter {
    var gravity: Gravity?
    var isFlat = false
    var pin: Double?
    var edgeOffset = 0.0
    var zeroX = 0.0
    var zeroY = 0.0

    mutating func update(_ g: Gravity, dt: Double) {
        let value = gravity?.filtered(toward: g, dt: dt) ?? g
        gravity = value
        isFlat = abs(value.z) > (isFlat ? 0.80 : 0.88)
    }

    var reading: Reading? {
        guard let g = gravity else { return nil }
        if isFlat { return .plane(g, zeroX: zeroX, zeroY: zeroY) }
        // The long edge is the device Y axis. Include Z so leaning away from
        // vertical is measured even when the phone has no side-to-side roll.
        let tilt = atan2(-g.y, hypot(g.x, g.z)) * 180 / .pi
        return .edge((g.x < 0 ? -tilt : tilt) - edgeOffset, pin: pin)
    }

    var canZero: Bool {
        guard let r = reading else { return false }
        return r.flat ? abs(gravity?.z ?? 0) > cos(5 * .pi / 180)
                      : abs(r.angle + edgeOffset) < 5
    }

    mutating func calibrate() {
        guard canZero, let g = gravity, let r = reading else { return }
        if r.flat {
            zeroX = atan2(g.x, abs(g.z))
            zeroY = atan2(g.y, abs(g.z))
        } else {
            edgeOffset += r.angle
            pin = nil
        }
    }
}
