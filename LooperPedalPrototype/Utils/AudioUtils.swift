import Foundation
import AVFoundation

struct AudioUtils {
    
    /// Multiplies each sample in the buffer by a gain factor
    static func applyGain(to buffer: AVAudioPCMBuffer, gain: Float) {
        let channelCount = Int(buffer.format.channelCount)
        let frameLength = Int(buffer.frameLength)
        
        for channel in 0..<channelCount {
            guard let channelData = buffer.floatChannelData?[channel] else { continue }
            for frame in 0..<frameLength {
                channelData[frame] *= gain
            }
        }
    }

    /// Returns duration of buffer in seconds
    static func duration(of buffer: AVAudioPCMBuffer) -> Double {
        return Double(buffer.frameLength) / buffer.format.sampleRate
    }

    /// Mixes two buffers additively (e.g., for overdubbing)
    static func mixBuffers(base: AVAudioPCMBuffer, overlay: AVAudioPCMBuffer) {
        let channelCount = Int(base.format.channelCount)
        let frameLength = min(Int(base.frameLength), Int(overlay.frameLength))
        
        for channel in 0..<channelCount {
            guard let baseData = base.floatChannelData?[channel],
                  let overlayData = overlay.floatChannelData?[channel] else { continue }

            for frame in 0..<frameLength {
                baseData[frame] += overlayData[frame]
            }
        }
    }

    /// Creates a new empty buffer of desired duration
    static func emptyBuffer(format: AVAudioFormat, duration: Double) -> AVAudioPCMBuffer? {
        let frameCapacity = AVAudioFrameCount(format.sampleRate * duration)
        return AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCapacity)
    }
}
