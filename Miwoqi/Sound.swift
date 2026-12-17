import AVFoundation

@MainActor
final class Sound {
    private var live: AVAudioPlayer?
    private var loops: [Cue: Data] = [:]
    private var previewPlayer: AVAudioPlayer?
    private var current = Cue.quiet
    private var lastChange = -Double.infinity
    private var sessionActive = false
    private var volume: Float = 0.65

    private func activate() throws {
        if !sessionActive {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default)
            try session.setActive(true)
            sessionActive = true
        }
    }

    func setVolume(_ value: Double) {
        volume = Float(value)
        live?.volume = volume
        previewPlayer?.volume = volume
    }

    func stop() {
        previewPlayer?.stop()
        previewPlayer = nil
        live?.stop()
        live = nil
        current = .quiet
        lastChange = -.infinity
        if sessionActive {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            sessionActive = false
        }
    }

    enum Failure: Error { case playback }

    func preview() throws {
        stop()
        try activate()
        let player = try AVAudioPlayer(data: Cue.preview())
        player.volume = volume
        guard player.play() else { throw Failure.playback }
        previewPlayer = player
    }

    var previewing: Bool { previewPlayer?.isPlaying == true }

    func update(_ cue: Cue, now: TimeInterval) throws {
        if cue == .quiet {
            if current != .quiet { stop() }
            return
        }
        guard cue != current || live?.isPlaying != true else { return }
        // Suppress momentary threshold chatter without delaying the first hit.
        if cue != .aligned && current != .quiet && now - lastChange < 0.07 { return }
        try activate()
        let data = loops[cue] ?? Cue.wav(cue.cycle())
        loops[cue] = data
        let player = try AVAudioPlayer(data: data)
        player.volume = volume
        player.numberOfLoops = -1
        live?.stop()
        guard player.play() else { throw Failure.playback }
        live = player
        current = cue
        lastChange = now
    }
}
