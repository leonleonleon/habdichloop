import Foundation
import AVFoundation
import Combine

class AudioEngineManager: ObservableObject {
    static let shared = AudioEngineManager()
    
    let engine = AVAudioEngine()
    private var format: AVAudioFormat
    private var loopTracks: [LoopTrack] = []
    private(set) var activeTrackIndex: Int = 0
    private var audioSession = AVAudioSession.sharedInstance()
    
    @Published var isEngineRunning: Bool = false
    @Published var inputLevel: Float = 0.0
    @Published var isMonitoring: Bool = false
    
    private var monitoringTimer: Timer?
    private var monitorNode = AVAudioMixerNode()
    
    private init() {
        // Format wird nach Session Setup gesetzt
        format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
        
        #if targetEnvironment(simulator)
        print("📱 Running on iOS Simulator - Audio recording may be limited")
        #endif
        
        setupWithPermissions()
    }
    
    private func setupWithPermissions() {
        #if !targetEnvironment(simulator)
        // Für echte Geräte: Permission prüfen
        PermissionManager.shared.requestMicrophonePermission { [weak self] granted in
            if granted {
                self?.setupSession()
                self?.setupEngine()
                self?.setupNotifications()
            } else {
                print("⚠️ Microphone permission required for recording")
                // Fallback: Nur Playback-Engine setup
                self?.setupPlaybackOnlyMode()
            }
        }
        #else
        // Für Simulator: Direkt setup
        setupSession()
        setupEngine()
        setupNotifications()
        #endif
    }
    
    private func setupPlaybackOnlyMode() {
        do {
            try audioSession.setCategory(.playback)
            try audioSession.setActive(true)
            print("🎧 Playback-only mode active (no microphone permission)")
        } catch {
            print("⚠️ Failed to setup playback mode: \(error.localizedDescription)")
        }
    }
    
    private func setupNotifications() {
        // Audio Session Interruption Notifications
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioSessionInterruption),
            name: AVAudioSession.interruptionNotification,
            object: audioSession
        )
        
        // Engine Configuration Change Notifications
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleEngineConfigurationChange),
            name: .AVAudioEngineConfigurationChange,
            object: engine
        )
    }
    
    @objc private func handleAudioSessionInterruption(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
            return
        }
        
        switch type {
        case .began:
            print("⏸️ Audio session interrupted")
            stopEngine()
        case .ended:
            print("▶️ Audio session interruption ended")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.setupSession()
                self?.setupEngine()
            }
        @unknown default:
            break
        }
    }
    
    @objc private func handleEngineConfigurationChange() {
        print("🔄 Engine configuration changed")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.setupEngine()
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        stopEngine()
    }
    
    private func setupSession() {
        do {
            // Session komplett zurücksetzen
            try audioSession.setActive(false)
            
            // Kurze Pause für Simulator
            Thread.sleep(forTimeInterval: 0.1)
            
            // Kategorie setzen mit Simulator-optimierten Optionen
            #if targetEnvironment(simulator)
            // Für Simulator: Einfachere Konfiguration
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            #else
            // Für echte Geräte: Vollständige Konfiguration
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth, .mixWithOthers])
            #endif
            
            // Sample Rate und Buffer setzen
            try audioSession.setPreferredSampleRate(44100.0)
            try audioSession.setPreferredIOBufferDuration(0.01) // 10ms für niedrige Latenz
            
            // Weitere Pause vor Aktivierung
            Thread.sleep(forTimeInterval: 0.05)
            
            // Session aktivieren
            try audioSession.setActive(true)
            print("✅ Audio session configured successfully")
            
        } catch {
            print("⚠️ Audio session error: \(error.localizedDescription)")
            
            // Fallback für Simulator: Minimale Konfiguration
            #if targetEnvironment(simulator)
            try? audioSession.setCategory(.playback)
            try? audioSession.setActive(true)
            print("📱 Using fallback session config for simulator")
            #endif
        }
    }
    
    private func setupEngine() {
        do {
            // Engine nur stoppen wenn sie läuft, aber nicht zurücksetzen
            if engine.isRunning {
                engine.stop()
                // Kurze Pause nach Stop
                Thread.sleep(forTimeInterval: 0.1)
            }
            
            // Sicherstellen, dass die Standard-Nodes verfügbar sind
            let _ = engine.inputNode  // Zugriff auf Input Node um es zu initialisieren
            let _ = engine.outputNode // Zugriff auf Output Node um es zu initialisieren
            let _ = engine.mainMixerNode // Zugriff auf Mixer Node
            
            // Monitor Node setup für Input-Monitoring
            setupMonitoringIfNeeded()
            
            // Format vom Input Node holen
            let inputFormat = engine.inputNode.outputFormat(forBus: 0)
            
            // Sicherstellen, dass wir ein gültiges Format haben
            if inputFormat.sampleRate > 0 {
                format = inputFormat
            } else {
                // Fallback auf Session Sample Rate
                let sessionSampleRate = audioSession.sampleRate
                if sessionSampleRate > 0 {
                    format = AVAudioFormat(standardFormatWithSampleRate: sessionSampleRate, channels: 1)!
                } else {
                    // Last resort fallback
                    format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
                }
            }
            
            print("🎵 Using format: \(format.sampleRate)Hz, \(format.channelCount) channels")
            
            // Engine vorbereiten
            engine.prepare()
            
            // Kurze Pause vor Start
            Thread.sleep(forTimeInterval: 0.05)
            
            // Engine starten
            try engine.start()
            isEngineRunning = true
            print("✅ Audio engine started successfully")
            
        } catch {
            print("🚨 Engine start failed: \(error.localizedDescription)")
            isEngineRunning = false
            
            // Fallback: Erneuter Versuch nach kurzer Pause
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.retryEngineSetup()
            }
        }
    }
    
    private func retryEngineSetup() {
        print("🔄 Retrying engine setup...")
        setupEngine()
    }
    
    func stopEngine() {
        if engine.isRunning {
            engine.stop()
        }
        
        // Stop monitoring if active
        if isMonitoring {
            stopMonitoring()
        }
        
        isEngineRunning = false
        print("🛑 Audio engine stopped")
    }
    
    func createTrack() -> LoopTrack {
        let track = LoopTrack(
            engine: engine,
            inputNode: engine.inputNode,
            format: format,
            trackIndex: loopTracks.count
        )
        loopTracks.append(track)
        return track
    }
    
    func getActiveTrack() -> LoopTrack? {
        guard activeTrackIndex < loopTracks.count else { return nil }
        return loopTracks[activeTrackIndex]
    }
    
    func getAllTracks() -> [LoopTrack] {
        return loopTracks
    }
    
    func switchToTrack(index: Int) {
        guard index >= 0 && index < loopTracks.count else { return }
        activeTrackIndex = index
        print("➡️ Switched to track \(index)")
    }
    
    func getTrackCount() -> Int {
        return loopTracks.count
    }
    
    func resetAllTracks() {
        loopTracks.forEach { $0.reset() }
        loopTracks.removeAll()
        activeTrackIndex = 0
        print("🔄 All tracks reset")
    }
    
    func availableInputs() -> [AVAudioSessionPortDescription] {
        return audioSession.availableInputs ?? []
    }
    
    func setPreferredInput(_ input: AVAudioSessionPortDescription) {
        do {
            try audioSession.setPreferredInput(input)
            print("🎤 Input changed to: \(input.portName)")
        } catch {
            print("⚠️ Failed to set input: \(error.localizedDescription)")
        }
    }
    
    func getAudioFileURL(for trackIndex: Int) -> URL {
        let filename = "track_\(trackIndex).wav"
        let path = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return path.appendingPathComponent(filename)
    }
    
    // MARK: - Monitoring Functions
    
    private func setupMonitoringIfNeeded() {
        // Monitor Node zum Engine hinzufügen falls nicht bereits vorhanden
        if !engine.attachedNodes.contains(monitorNode) {
            engine.attach(monitorNode)
        }
    }
    
    func startMonitoring() {
        guard !isMonitoring else { return }
        
        do {
            // Verwende Monitor Node für saubere Trennung zwischen Recording und Monitoring
            engine.connect(engine.inputNode, to: monitorNode, format: format)
            engine.connect(monitorNode, to: engine.mainMixerNode, format: format)
            
            // Für VU Meter verwenden wir einen einfacheren Ansatz ohne Tap-Konflikt
            startVUMeterTimer() // Verwende Timer-basierte Simulation auch auf echten Geräten
            
            isMonitoring = true
            print("🎧 Input monitoring started")
            
        } catch {
            print("⚠️ Failed to start monitoring: \(error.localizedDescription)")
        }
    }
    
    func stopMonitoring() {
        guard isMonitoring else { return }
        
        // Monitor Node disconnects
        engine.disconnectNodeInput(monitorNode)
        engine.disconnectNodeOutput(monitorNode)
        
        // Timer stoppen
        stopVUMeterTimer()
        
        isMonitoring = false
        inputLevel = 0.0
        print("🔇 Input monitoring stopped")
    }
    
    func toggleMonitoring() {
        if isMonitoring {
            stopMonitoring()
        } else {
            startMonitoring()
        }
    }
    
    private func startVUMeterTimer() {
        monitoringTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            self?.updateInputLevel()
        }
    }
    
    private func stopVUMeterTimer() {
        monitoringTimer?.invalidate()
        monitoringTimer = nil
    }
    
    private func updateInputLevel() {
        // Vereinfachte VU Meter Implementation für Demo
        // Für eine echte App würde man hier echte Audio-Analyse implementieren
        let mockLevel = Float.random(in: 0.1...0.7)
        DispatchQueue.main.async {
            self.inputLevel = mockLevel
        }
    }
}
