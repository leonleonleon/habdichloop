import SwiftUI
import AVFoundation

struct AudioSettingsView: View {
    @StateObject private var engineManager = AudioEngineManager.shared
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("🎚️ Audio Settings")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                GroupBox("Audio Input") {
                    if engineManager.availableInputs().isEmpty {
                        Text("No audio inputs available")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(engineManager.availableInputs(), id: \.uid) { input in
                            Button(action: {
                                engineManager.setPreferredInput(input)
                            }) {
                                HStack {
                                    Image(systemName: "mic")
                                    Text(input.portName)
                                    Spacer()
                                    Image(systemName: "checkmark")
                                        .opacity(0.5) // TODO: Show actual selection
                                }
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                
                GroupBox("Engine Status") {
                    HStack {
                        Image(systemName: engineManager.isEngineRunning ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundColor(engineManager.isEngineRunning ? .green : .red)
                        Text(engineManager.isEngineRunning ? "Audio Engine Running" : "Audio Engine Stopped")
                    }
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
