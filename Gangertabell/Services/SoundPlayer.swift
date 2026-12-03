import AppKit

enum SoundEffect {
    case correct, wrong, combo, personalBest, achievement, gameOver

    /// Systemljud från /System/Library/Sounds.
    var soundName: NSSound.Name {
        switch self {
        case .correct: "Tink"
        case .wrong: "Basso"
        case .combo: "Glass"
        case .personalBest: "Hero"
        case .achievement: "Purr"
        case .gameOver: "Sosumi"
        }
    }
}

@MainActor
final class SoundPlayer {
    var enabled = true

    func play(_ effect: SoundEffect) {
        guard enabled, let sound = NSSound(named: effect.soundName) else { return }
        sound.stop()
        sound.play()
    }
}
