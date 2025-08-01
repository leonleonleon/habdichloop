import Foundation

struct TrackState: Identifiable {
    let id = UUID()
    var volume: Float
    var inputSource: String
    var isMuted: Bool
    var filename: String? // Für WAV-Export/Laden später

    init(volume: Float = 1.0, inputSource: String = "Default", isMuted: Bool = false, filename: String? = nil) {
        self.volume = volume
        self.inputSource = inputSource
        self.isMuted = isMuted
        self.filename = filename
    }
}
