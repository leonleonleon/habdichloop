import Foundation

@MainActor
class AppState: ObservableObject {
    @Published var isRecording: Bool = false
    @Published var isPlaying: Bool = false
    @Published var isOverdubbing: Bool = false
    @Published var activeTrackIndex: Int = 0
    @Published var bpm: Double = 120.0
    @Published var trackCount: Int = 4
    @Published var masterLoopDuration: Double = 0.0
    
    // Audio settings
    @Published var inputGain: Float = 0.8
    @Published var outputVolume: Float = 1.0
    @Published var metronomeEnabled: Bool = false
    @Published var clickTrackVolume: Float = 0.5
    
    // UI State
    @Published var showingSettings: Bool = false
    @Published var showingTrackDetails: Bool = false
    
    func reset() {
        isRecording = false
        isPlaying = false
        isOverdubbing = false
        activeTrackIndex = 0
        bpm = 120.0
        masterLoopDuration = 0.0
        showingSettings = false
        showingTrackDetails = false
    }
}
