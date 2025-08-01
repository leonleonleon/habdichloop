import Foundation
import Combine

class LoopManager: ObservableObject {
    private var clock = ClockManager()
    private(set) var isInitialLoopSet = false
    
    @Published var masterBPM: Double = 120.0
    @Published var masterLoopLength: Double = 0.0
    
    func setInitialLoopLength(seconds: Double) {
        guard !isInitialLoopSet else { return }
        
        clock.setLoopLength(seconds: seconds)
        masterBPM = clock.getBPM()
        masterLoopLength = seconds
        isInitialLoopSet = true
        
        print("🎯 Master loop set: \(seconds)s at \(masterBPM) BPM")
    }
    
    func getBPM() -> Double {
        return clock.getBPM()
    }
    
    func getQuantizedStartTime(currentTime: Double) -> Double {
        return clock.getQuantizedStartTime(currentTime: currentTime)
    }
    
    func resetAll() {
        clock.resetTempo()
        isInitialLoopSet = false
        masterBPM = 120.0
        masterLoopLength = 0.0
        print("🔄 Loop manager reset")
    }
    
    func isInSync(trackLength: Double, tolerance: Double = 0.1) -> Bool {
        guard masterLoopLength > 0 else { return true }
        
        let ratio = trackLength / masterLoopLength
        let nearestInteger = round(ratio)
        
        return abs(ratio - nearestInteger) < tolerance
    }
}
