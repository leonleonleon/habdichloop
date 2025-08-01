import Foundation
import AVFoundation
import Combine

class LoopTrack: ObservableObject {
    private let engine: AVAudioEngine
    private var inputNode: AVAudioInputNode
    let format: AVAudioFormat
    private let trackIndex: Int
    private var audioFile: AVAudioFile?
    private var playerNode = AVAudioPlayerNode()
    var recordingBuffer: AVAudioPCMBuffer?
    
    @Published var isRecording: Bool = false
    @Published var isPlaying: Bool = false
    @Published var isOverdubbing: Bool = false
    @Published var hasContent: Bool = false
    @Published var volume: Float = 1.0
    
    private var isRecordingTapInstalled = false
    
    init(engine: AVAudioEngine, inputNode: AVAudioInputNode, format: AVAudioFormat, trackIndex: Int) {
        self.engine = engine
        self.inputNode = inputNode
        self.format = format
        self.trackIndex = trackIndex
        setupPlayer()
    }
    
    deinit {
        cleanup()
    }
    
    private func setupPlayer() {
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: format)
    }
    
    func startRecording() {
        guard !isRecording && !isRecordingTapInstalled else {
            print("⚠️ Already recording on track \(trackIndex)")
            return
        }
        
        let fileURL = AudioEngineManager.shared.getAudioFileURL(for: trackIndex)
        
        // Alte Datei löschen falls vorhanden
        if FileManager.default.fileExists(atPath: fileURL.path) {
            try? FileManager.default.removeItem(at: fileURL)
        }
        
        #if targetEnvironment(simulator)
        // Simulator: Mock-Aufnahme mit Test-Audio
        startMockRecording(fileURL: fileURL)
        #else
        // Echtes Gerät: Normale Aufnahme
        startRealRecording(fileURL: fileURL)
        #endif
    }
    
    #if targetEnvironment(simulator)
    private func startMockRecording(fileURL: URL) {
        do {
            audioFile = try AVAudioFile(forWriting: fileURL, settings: format.settings)
            isRecording = true
            print("🎙️ Mock recording started on track \(trackIndex)")
            
            // Simuliere Aufnahme mit Test-Ton (kürzere Dauer für schnelle Tests)
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.generateMockAudio(duration: 2.0) // 2 Sekunden für Tests
            }
            
        } catch {
            print("🚨 Error creating mock audio file: \(error.localizedDescription)")
            isRecording = false
        }
    }
    
    private func generateMockAudio(duration: Double = 2.0) {
        guard let audioFile = audioFile, isRecording else { return }
        
        let sampleRate = format.sampleRate
        let channels = format.channelCount
        let frameCount: AVAudioFrameCount = 1024
        let totalFrames = Int(sampleRate * duration)
        let frequency: Float = 440.0 + Float(trackIndex * 110) // Verschiedene Töne pro Track
        
        var phase: Float = 0.0
        let phaseIncrement = Float(2.0 * Double.pi * Double(frequency) / sampleRate)
        
        do {
            for frameIndex in stride(from: 0, to: totalFrames, by: Int(frameCount)) {
                guard isRecording else { break }
                
                let framesToWrite = min(frameCount, AVAudioFrameCount(totalFrames - frameIndex))
                
                guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: framesToWrite) else {
                    continue
                }
                
                buffer.frameLength = framesToWrite
                
                // Generiere Sinus-Welle
                if let channelData = buffer.floatChannelData {
                    for frame in 0..<Int(framesToWrite) {
                        let sample = sin(phase) * 0.3 // Leise Test-Ton
                        for channel in 0..<Int(channels) {
                            channelData[channel][frame] = sample
                        }
                        phase += phaseIncrement
                        if phase >= Float(2.0 * Double.pi) {
                            phase -= Float(2.0 * Double.pi)
                        }
                    }
                }
                
                try audioFile.write(from: buffer)
                
                // Kleine Pause um echte Aufnahme zu simulieren
                Thread.sleep(forTimeInterval: Double(framesToWrite) / sampleRate)
            }
        } catch {
            print("🚨 Mock recording error: \(error.localizedDescription)")
        }
    }
    #endif
    
    private func startRealRecording(fileURL: URL) {
        do {
            let inputFormat = inputNode.outputFormat(forBus: 0)
            audioFile = try AVAudioFile(forWriting: fileURL, settings: inputFormat.settings)
            
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: inputFormat) { [weak self] buffer, _ in
                guard let self = self, self.isRecording, let audioFile = self.audioFile else { return }
                
                do {
                    try audioFile.write(from: buffer)
                } catch {
                    print("🚨 Recording error: \(error.localizedDescription)")
                    DispatchQueue.main.async {
                        self.isRecording = false
                    }
                }
            }
            
            isRecordingTapInstalled = true
            isRecording = true
            print("🎙️ Recording started on track \(trackIndex)")
            
        } catch {
            print("🚨 Error creating audio file: \(error.localizedDescription)")
            isRecording = false
            isRecordingTapInstalled = false
        }
    }
    
    func stopRecording() {
        guard isRecording else { return }
        
        isRecording = false
        
        #if targetEnvironment(simulator)
        // Simulator: Einfach stoppen
        print("✅ Mock recording stopped for track \(trackIndex)")
        #else
        // Echtes Gerät: Tap entfernen
        if isRecordingTapInstalled {
            inputNode.removeTap(onBus: 0)
            isRecordingTapInstalled = false
        }
        print("✅ Recording stopped for track \(trackIndex)")
        #endif
        
        // AudioFile schließen und nil setzen
        audioFile = nil
        
        // Kurz warten damit die Datei komplett geschrieben wird
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.loadRecordedContent()
        }
    }
    
    private func loadRecordedContent() {
        let fileURL = AudioEngineManager.shared.getAudioFileURL(for: trackIndex)
        
        do {
            let file = try AVAudioFile(forReading: fileURL)
            
            // Validierung: Prüfe ob die Datei genügend Inhalt hat
            // Minimum: 0.1 Sekunden bei der Sample Rate
            let minimumFrames = AVAudioFrameCount(file.processingFormat.sampleRate * 0.1)
            guard file.length > minimumFrames else {
                print("⚠️ Audio file too short for track \(trackIndex): \(file.length) frames (min: \(minimumFrames))")
                hasContent = false
                return
            }
            
            // Sicherstellen, dass frameCapacity nicht 0 ist
            let frameCapacity = AVAudioFrameCount(file.length)
            guard frameCapacity > 0 else {
                print("⚠️ Invalid frame capacity (0) for track \(trackIndex)")
                hasContent = false
                return
            }
            
            recordingBuffer = AVAudioPCMBuffer(
                pcmFormat: file.processingFormat,
                frameCapacity: frameCapacity
            )
            
            guard let buffer = recordingBuffer else {
                print("⚠️ Failed to create PCM buffer for track \(trackIndex)")
                hasContent = false
                return
            }
            
            try file.read(into: buffer)
            hasContent = true
            print("✅ Loaded \(file.length) frames for track \(trackIndex)")
            print("🎵 Track \(trackIndex) ready for playback")
            
        } catch {
            print("⚠️ Failed to load recorded content: \(error.localizedDescription)")
            hasContent = false
            recordingBuffer = nil
        }
    }
    
    func playLoop() {
        guard hasContent, let buffer = recordingBuffer else {
            print("❌ Cannot play track \(trackIndex) - no content available")
            return
        }
        
        // Stop if already playing to allow restart
        if isPlaying {
            playerNode.stop()
            isPlaying = false
        }
        
        playerNode.scheduleBuffer(buffer, at: nil, options: .loops) { [weak self] in
            DispatchQueue.main.async {
                // Note: This won't be called with .loops option
                print("🔄 Loop completed on track \(self?.trackIndex ?? -1)")
            }
        }
        
        do {
            if !playerNode.isPlaying {
                playerNode.play()
                print("🎵 PlayerNode started for track \(trackIndex)")
            } else {
                print("🔄 PlayerNode was already playing for track \(trackIndex)")
            }
            
            isPlaying = true
            print("▶️ Playing track \(trackIndex) (buffer frames: \(buffer.frameLength))")
        }
    }
    
    func stopPlayback() {
        guard isPlaying else { return }
        
        playerNode.stop()
        isPlaying = false
        print("⏹️ Stopped track \(trackIndex)")
    }
    
    func overdub() {
        guard hasContent && isPlaying else {
            print("⚠️ Cannot overdub - track must be playing and have content")
            return
        }
        
        // Start recording while playing (overdub)
        if !isOverdubbing {
            isOverdubbing = true
            print("🔁 Overdub started on track \(trackIndex)")
            // TODO: Implement actual overdub recording logic
        }
    }
    
    func stopOverdub() {
        guard isOverdubbing else { return }
        
        isOverdubbing = false
        print("⛔️ Overdub stopped on track \(trackIndex)")
    }
    
    func reset() {
        stopPlayback()
        stopRecording()
        cleanup()
        
        hasContent = false
        recordingBuffer = nil
        
        // Delete audio file
        let fileURL = AudioEngineManager.shared.getAudioFileURL(for: trackIndex)
        try? FileManager.default.removeItem(at: fileURL)
        
        print("🗑️ Track \(trackIndex) reset")
    }
    
    private func cleanup() {
        #if !targetEnvironment(simulator)
        if isRecordingTapInstalled {
            inputNode.removeTap(onBus: 0)
            isRecordingTapInstalled = false
        }
        #endif
        
        if playerNode.isPlaying {
            playerNode.stop()
        }
        
        isRecording = false
        isPlaying = false
        isOverdubbing = false
    }
}
