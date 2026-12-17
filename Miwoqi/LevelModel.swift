import SwiftUI
import CoreMotion

@MainActor
final class LevelModel: ObservableObject {
    @Published private(set) var reading: Reading?
    @Published private(set) var paused = false
    @Published private(set) var problem: String?
    @Published var audioError = false
    @Published var demoAngle = -2.4 { didSet { if demo { receive(.edge(demoAngle)) } } }
    @Published var demo = false { didSet { if oldValue != demo { resetSource() } } }
    @Published var soundOn = UserDefaults.standard.object(forKey: "audio") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(soundOn, forKey: "audio")
            refreshSound()
        }
    }
    @Published var tolerance = UserDefaults.standard.object(forKey: "tolerance") as? Double ?? 0.1 {
        didSet {
            UserDefaults.standard.set(tolerance, forKey: "tolerance")
            refreshSound()
        }
    }
    @Published var volume = UserDefaults.standard.object(forKey: "volume") as? Double ?? 0.65 {
        didSet {
            UserDefaults.standard.set(volume, forKey: "volume")
            audio.setVolume(volume)
        }
    }
    @Published var inMenu = false {
        didSet {
            stopPreview()
            refreshSound()
        }
    }
    @Published var previewing = false
    @Published private(set) var meter = Meter()
    private let audio = Sound()
    private let motion = CMMotionManager()
    private var active = false
    private var lastSample = 0.0
    private var watchdog: Task<Void, Never>?
    private var previewTimer: Task<Void, Never>?
    private var generation = 0

    init() {
        #if targetEnvironment(simulator)
        demo = true
        #endif
        loadOffsets()
        audio.setVolume(volume)
    }

    private func loadOffsets() {
        if demo { return }
        meter.edgeOffset = UserDefaults.standard.double(forKey: "edgeOffset")
        meter.zeroX = UserDefaults.standard.double(forKey: "zeroX")
        meter.zeroY = UserDefaults.standard.double(forKey: "zeroY")
    }

    func setActive(_ value: Bool) {
        active = value
        UIApplication.shared.isIdleTimerDisabled = active && !paused
        if !active {
            stop()
        } else if !paused {
            start()
        }
    }

    func hold() {
        paused.toggle()
        UIApplication.shared.isIdleTimerDisabled = active && !paused
        if paused { stop() } else { start() }
    }

    private func resetSource() {
        stop()
        meter = Meter()
        loadOffsets()
        paused = false
        reading = nil
        setActive(active)
    }

    private func stop() {
        generation += 1
        watchdog?.cancel()
        motion.stopDeviceMotionUpdates()
        stopPreview()
        meter.gravity = nil
    }

    func start() {
        guard active && !paused else { return }
        stop()
        problem = nil
        reading = nil
        if demo { receive(.edge(demoAngle)); return }
        guard motion.isDeviceMotionAvailable else {
            problem = "设备未提供运动数据"
            return
        }
        lastSample = ProcessInfo.processInfo.systemUptime
        let token = generation
        motion.deviceMotionUpdateInterval = 1.0 / 60
        motion.startDeviceMotionUpdates(to: .main) { [weak self] sample, error in
            guard let self, self.generation == token else { return }
            guard let g = sample?.gravity, error == nil else {
                self.fail()
                return
            }
            self.receive(Gravity(x: g.x, y: g.y, z: g.z))
        }
        watchdog = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled, let self else { return }
                if ProcessInfo.processInfo.systemUptime - self.lastSample > 1.5 {
                    self.fail()
                    return
                }
            }
        }
    }

    private func fail() {
        stop()
        reading = nil
        problem = "运动数据中断，请重试"
    }

    private func receive(_ g: Gravity) {
        guard active && !paused else { return }
        let now = ProcessInfo.processInfo.systemUptime
        meter.update(g, dt: demo ? 10 : now - lastSample)
        lastSample = now
        reading = meter.reading
        refreshSound()
    }

    func pin(_ angle: Double?) {
        meter.pin = angle
        reading = meter.reading
        refreshSound()
    }

    func zero(reset: Bool = false) {
        if reset {
            meter.edgeOffset = 0
            meter.zeroX = 0
            meter.zeroY = 0
        } else {
            meter.calibrate()
        }
        if !demo {
            let defaults = UserDefaults.standard
            defaults.set(meter.edgeOffset, forKey: "edgeOffset")
            defaults.set(meter.zeroX, forKey: "zeroX")
            defaults.set(meter.zeroY, forKey: "zeroY")
        }
        if !paused { reading = meter.reading }
    }

    private func refreshSound() {
        guard !inMenu else { return }
        guard let r = reading, active, !paused, soundOn else {
            audio.stop()
            return
        }
        do {
            try audio.update(Cue(error: r.error, tolerance: tolerance), now: ProcessInfo.processInfo.systemUptime)
        } catch {
            soundOn = false
            audioError = true
        }
    }

    private func stopPreview() {
        previewTimer?.cancel()
        audio.stop()
        previewing = false
    }

    func togglePreview() {
        if previewing { stopPreview(); return }
        do {
            try audio.preview()
            previewing = true
            previewTimer = Task { [weak self] in
                while self?.audio.previewing == true {
                    try? await Task.sleep(nanoseconds: 150_000_000)
                    if Task.isCancelled { return }
                }
                self?.stopPreview()
            }
        } catch {
            stopPreview()
            audioError = true
        }
    }
}
