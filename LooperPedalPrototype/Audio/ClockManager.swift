import Foundation

class ClockManager: ObservableObject {
    private var loopLengthInSeconds: Double = 0
    private var bpm: Double = 120.0
    private var isTempoLocked = false
    
    @Published var currentBPM: Double = 120.0
    
    func setLoopLength(seconds: Double) {
        guard !isTempoLocked && seconds > 0 else { return }
        loopLengthInSeconds = seconds
        bpm = calculateBPM(from: seconds)
        currentBPM = bpm
        isTempoLocked = true
        print("🎵 Tempo locked: \(bpm) BPM from \(seconds)s loop")
    }
    
    func getBPM() -> Double {
        return bpm
    }
    
    func getQuantizedStartTime(currentTime: Double) -> Double {
        guard loopLengthInSeconds > 0 else { return currentTime }
        let cycles = floor(currentTime / loopLengthInSeconds)
        return loopLengthInSeconds * (cycles + 1)
    }
    
    func resetTempo() {
        isTempoLocked = false
        loopLengthInSeconds = 0
        bpm = 120.0
        currentBPM = 120.0
        print("🔄 Tempo reset")
    }
    
    private func calculateBPM(from seconds: Double) -> Double {
        // Treat full loop as one measure of 4/4
        return (60.0 / seconds) * 4.0
    }
    
    func getLoopLength() -> Double {
        return loopLengthInSeconds
    }
    
    func isTempoSet() -> Bool {
        return isTempoLocked
    }
}
