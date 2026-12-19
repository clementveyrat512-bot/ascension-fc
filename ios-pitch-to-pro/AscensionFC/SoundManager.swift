import AVFoundation

/// Musique d'ambiance (hors match), ambiance de supporters (match 2D) et jingle de but.
@MainActor
final class SoundManager {
    static let shared = SoundManager()

    private var menu: AVAudioPlayer?
    private var crowd: AVAudioPlayer?
    private var jingle: AVAudioPlayer?
    private var inMatch = false

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        menu = load("menu_ambient", volume: 0.35, loop: true)
        crowd = load("crowd_loop", volume: 0.5, loop: true)
        jingle = load("goal_jingle", volume: 0.9, loop: false)
    }

    private func load(_ name: String, volume: Float, loop: Bool) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3"),
              let p = try? AVAudioPlayer(contentsOf: url) else { return nil }
        p.volume = volume
        p.numberOfLoops = loop ? -1 : 0
        p.prepareToPlay()
        return p
    }

    /// Musique d'ambiance, partout sauf pendant le match 2D.
    func startMenu() {
        inMatch = false
        crowd?.setVolume(0, fadeDuration: 0.6)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self, !self.inMatch else { return }
            self.crowd?.pause()
        }
        guard let menu else { return }
        if !menu.isPlaying { menu.volume = 0; menu.play() }
        menu.setVolume(0.35, fadeDuration: 1.0)
    }

    func startMatch() {
        inMatch = true
        menu?.pause()
        guard let crowd else { return }
        crowd.currentTime = 0
        crowd.volume = 0
        crowd.play()
        crowd.setVolume(0.5, fadeDuration: 1.0)
    }

    func goal() {
        guard inMatch else { return }
        crowd?.setVolume(0.2, fadeDuration: 0.2)
        jingle?.currentTime = 0
        jingle?.play()
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.5) { [weak self] in
            guard let self, self.inMatch else { return }
            self.crowd?.setVolume(0.5, fadeDuration: 1.0)
        }
    }
}
