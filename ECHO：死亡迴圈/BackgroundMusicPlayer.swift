import AVFAudio
import Foundation

@MainActor
final class BackgroundMusicPlayer {
    static let shared = BackgroundMusicPlayer()
    static let preferenceKey = "backgroundMusicEnabled"

    private var audioPlayer: AVAudioPlayer?

    private init() {}

    func applySavedPreference() {
        let defaults = UserDefaults.standard
        let isEnabled = defaults.object(forKey: Self.preferenceKey) == nil
            ? true
            : defaults.bool(forKey: Self.preferenceKey)
        setPlaybackEnabled(isEnabled)
    }

    func setPlaybackEnabled(_ isEnabled: Bool) {
        if isEnabled {
            play()
        } else {
            stop()
        }
    }

    private func play() {
        if audioPlayer == nil {
            configurePlayer()
        }

        guard let audioPlayer, !audioPlayer.isPlaying else { return }
        audioPlayer.play()
    }

    private func stop() {
        audioPlayer?.stop()
        audioPlayer?.currentTime = 0
    }

    private func configurePlayer() {
        guard let musicURL = Bundle.main.url(
            forResource: "BackgroundMusic",
            withExtension: "mp3"
        ) else {
            return
        }

        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try audioSession.setActive(true)

            let player = try AVAudioPlayer(contentsOf: musicURL)
            player.numberOfLoops = -1
            player.prepareToPlay()
            audioPlayer = player
        } catch {
            audioPlayer = nil
        }
    }
}
