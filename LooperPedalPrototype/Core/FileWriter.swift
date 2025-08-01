import Foundation
import AVFoundation

class FileWriter {
    /// Saves a track’s buffer to a WAV file at given path
    static func save(buffer: AVAudioPCMBuffer, format: AVAudioFormat, to filename: String) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        
        do {
            let file = try AVAudioFile(forWriting: url, settings: format.settings, commonFormat: .pcmFormatFloat32, interleaved: false)
            try file.write(from: buffer)
            print("✅ Saved loop to \(url.path)")
        } catch {
            print("❌ Error saving WAV file: \(error)")
        }
    }

    /// Loads a buffer from a WAV file (future use)
    static func load(from filename: String) -> AVAudioPCMBuffer? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        
        do {
            let file = try AVAudioFile(forReading: url)
            let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: UInt32(file.length))!
            try file.read(into: buffer)
            return buffer
        } catch {
            print("❌ Error loading WAV file: \(error)")
            return nil
        }
    }
}
