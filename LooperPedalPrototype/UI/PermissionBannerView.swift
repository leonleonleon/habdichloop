import SwiftUI
import AVFoundation

struct PermissionBannerView: View {
    @State private var showPermissionAlert = false
    @State private var permissionStatus: AVAudioSession.RecordPermission = .undetermined
    
    var body: some View {
        Group {
            if permissionStatus == .denied {
                HStack {
                    Image(systemName: "mic.slash.fill")
                        .foregroundColor(.red)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Microphone Access Denied")
                            .font(.headline)
                            .foregroundColor(.red)
                        Text("Recording is disabled. Tap to open Settings.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Button("Settings") {
                        PermissionManager.shared.openAppSettings()
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                    .tint(.red)
                }
                .padding()
                .background(Color.red.opacity(0.1))
                .cornerRadius(8)
                .onTapGesture {
                    PermissionManager.shared.openAppSettings()
                }
            } else if permissionStatus == .undetermined {
                HStack {
                    Image(systemName: "mic.circle")
                        .foregroundColor(.orange)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Microphone Permission Required")
                            .font(.headline)
                            .foregroundColor(.orange)
                        Text("Tap to request microphone access for recording.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    Button("Allow") {
                        requestPermission()
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)
                    .tint(.orange)
                }
                .padding()
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
                .onTapGesture {
                    requestPermission()
                }
            }
        }
        .onAppear {
            checkPermissionStatus()
        }
    }
    
    private func checkPermissionStatus() {
        permissionStatus = PermissionManager.shared.microphonePermissionStatus()
    }
    
    private func requestPermission() {
        PermissionManager.shared.requestMicrophonePermission { granted in
            DispatchQueue.main.async {
                permissionStatus = granted ? .granted : .denied
            }
        }
    }
}

#Preview {
    VStack {
        PermissionBannerView()
        Spacer()
    }
    .padding()
}
