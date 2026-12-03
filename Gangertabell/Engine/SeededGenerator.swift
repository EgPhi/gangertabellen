import Foundation

/// SplitMix64. Deterministisk och plattformsoberoende, så att den dagliga utmaningen blir samma för alla.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Heltal i 0..<upper utan att förlita sig på standardbibliotekets (ospecificerade) algoritm.
    mutating func nextInt(below upper: Int) -> Int {
        precondition(upper > 0)
        return Int(next() % UInt64(upper))
    }
}
