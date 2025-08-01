import Foundation
import SwiftUI
import Combine

class LooperViewModel: ObservableObject {
    private let audioEngine = AudioEngineManager.shared
    private let loopManager = LoopManager()
    private var cancellables = Set<AnyCancellable>()
    
    @Published var isRecording: Bool = false
    @Published var isPlaying: Bool = false
    @Published var isOverdubbing: Bool = false
    @Published var currentTrackIndex: Int = 0
    @Published var trackCount: Int = 0
    @Published var bpm: Double = 120.0
    @Published var tracks: [LoopTrack] = []
    @Published var volumeLevels: [Float] = [1.0, 1.0, 1.0, 1.0] // Kompatibilität mit alter TrackView
    @Published var inputLevel: Float = 0.0
    @Published var isMonitoring: Bool = false
    
    init() {
        setupBindings()
        createInitialTracks()
    }
    
    private func setupBindings() {
        // Listen to active track changes
        $currentTrackIndex
            .sink { [weak self] index in
                self?.audioEngine.switchToTrack(index: index)
            }
            .store(in: &cancellables)
        
        // Listen to audio engine input level
        audioEngine.$inputLevel
            .assign(to: &$inputLevel)
        
        // Listen to monitoring state
        audioEngine.$isMonitoring
            .assign(to: &$isMonitoring)
    }
    
    private func createInitialTracks() {
        // Create 4 initial tracks
        for _ in 0..<4 {
            let track = audioEngine.createTrack()
            tracks.append(track)
        }
        trackCount = tracks.count
    }
    
    // MARK: - Recording Functions
    func record() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }
    
    func startRecording() {
        guard let activeTrack = audioEngine.getActiveTrack() else { return }
        
        activeTrack.startRecording()
        isRecording = true
    }
    
    func stopRecording() {
        guard let activeTrack = audioEngine.getActiveTrack() else { return }
        
        activeTrack.stopRecording()
        isRecording = false
        
        // Update BPM from first recorded loop
        if !loopManager.isInitialLoopSet {
            updateBPMFromRecording(activeTrack)
        }
        
        // Automatically start playback after recording if this is the first track
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            if activeTrack.hasContent && !self!.isPlaying {
                print("🎵 Auto-starting playback for newly recorded track")
                self?.playActiveTrack()
            }
        }
    }
    
    private func updateBPMFromRecording(_ track: LoopTrack) {
        guard let buffer = track.recordingBuffer else { return }
        
        let seconds = Double(buffer.frameLength) / track.format.sampleRate
        loopManager.setInitialLoopLength(seconds: seconds)
        bpm = loopManager.getBPM()
        
        print("🎵 BPM set to: \(bpm) from loop length: \(seconds)s")
    }
    
    // MARK: - Playback Functions
    func togglePlay() {
        if isPlaying {
            stopAll()
        } else {
            playActiveTrack()
        }
    }
    
    func playActiveTrack() {
        guard let activeTrack = audioEngine.getActiveTrack() else {
            print("⚠️ No active track available")
            return
        }
        
        if activeTrack.hasContent {
            print("🎵 Starting playback for track \(currentTrackIndex)")
            activeTrack.playLoop()
            isPlaying = activeTrack.isPlaying
        } else {
            print("⚠️ Track \(currentTrackIndex) has no content to play")
        }
    }
    
    func playAll() {
        tracks.forEach { track in
            if track.hasContent {
                track.playLoop()
            }
        }
        isPlaying = true
    }
    
    func stopAll() {
        tracks.forEach { $0.stopPlayback() }
        isPlaying = false
    }
    
    // MARK: - Overdub Functions
    func overdub() {
        guard let activeTrack = audioEngine.getActiveTrack() else { return }
        
        if isOverdubbing {
            activeTrack.stopOverdub()
            isOverdubbing = false
        } else {
            activeTrack.overdub()
            isOverdubbing = true
        }
    }
    
    // MARK: - Track Management
    func nextTrack() {
        let nextIndex = (currentTrackIndex + 1) % max(tracks.count, 1)
        currentTrackIndex = nextIndex
    }
    
    func switchToTrack(_ index: Int) {
        guard index >= 0 && index < tracks.count else { return }
        currentTrackIndex = index
    }
    
    func previousTrack() {
        let prevIndex = currentTrackIndex > 0 ? currentTrackIndex - 1 : tracks.count - 1
        currentTrackIndex = prevIndex
    }
    
    func addTrack() {
        let track = audioEngine.createTrack()
        tracks.append(track)
        trackCount = tracks.count
        volumeLevels.append(1.0) // Für Kompatibilität
    }
    
    // MARK: - Utility Functions
    func undo() {
        // Reset current track
        guard currentTrackIndex < tracks.count else { return }
        tracks[currentTrackIndex].reset()
        print("↩️ Undid track \(currentTrackIndex)")
    }
    
    func resetAll() {
        audioEngine.resetAllTracks()
        loopManager.resetAll()
        
        tracks.removeAll()
        createInitialTracks()
        
        isRecording = false
        isPlaying = false
        isOverdubbing = false
        currentTrackIndex = 0
        bpm = 120.0
        volumeLevels = [1.0, 1.0, 1.0, 1.0]
        
        print("🔄 Complete reset performed")
    }
    
    func getActiveTrack() -> LoopTrack? {
        return audioEngine.getActiveTrack()
    }
    
    // MARK: - Monitoring Functions
    
    func toggleMonitoring() {
        audioEngine.toggleMonitoring()
    }
}
