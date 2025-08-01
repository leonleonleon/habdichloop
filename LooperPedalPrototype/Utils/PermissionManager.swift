import Foundation
import AVFoundation
import UIKit

class PermissionManager {
    static let shared = PermissionManager()
    
    private init() {}
    
    func requestMicrophonePermission(completion: @escaping (Bool) -> Void) {
        switch AVAudioSession.sharedInstance().recordPermission {
        case .granted:
            print("✅ Microphone permission already granted")
            completion(true)
        case .denied:
            print("❌ Microphone permission denied")
            completion(false)
        case .undetermined:
            print("🤔 Requesting microphone permission...")
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                DispatchQueue.main.async {
                    if granted {
                        print("✅ Microphone permission granted")
                        completion(true)
                    } else {
                        print("❌ Microphone permission denied by user")
                        completion(false)
                    }
                }
            }
        @unknown default:
            print("❓ Unknown microphone permission state")
            completion(false)
        }
    }
    
    func microphonePermissionStatus() -> AVAudioSession.RecordPermission {
        return AVAudioSession.sharedInstance().recordPermission
    }
    
    func openAppSettings() {
        guard let settingsUrl = URL(string: UIApplication.openSettingsURLString) else { return }
        
        if UIApplication.shared.canOpenURL(settingsUrl) {
            UIApplication.shared.open(settingsUrl)
        }
    }
}
