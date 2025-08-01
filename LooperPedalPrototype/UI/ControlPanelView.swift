import SwiftUI

struct ControlPanelView: View {
    @ObservedObject var viewModel: LooperViewModel

    var body: some View {
        VStack(spacing: 12) {
            // VU Meter for input monitoring
            VUMeterView()
            
            // Status display
            HStack {
                Text("Track \(viewModel.currentTrackIndex + 1)/\(viewModel.trackCount)")
                    .font(.headline)
                
                Spacer()
                
                Text("BPM: \(Int(viewModel.bpm))")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            // Primary controls
            HStack(spacing: 20) {
                // Record button with LED
                VStack {
                    LEDCircleView(isActive: viewModel.isRecording)
                    
                    Button("Record") {
                        viewModel.record()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(viewModel.isRecording ? .red : .blue)
                }
                
                // Play button with LED
                VStack {
                    LEDCircleView(isActive: viewModel.isPlaying)
                    
                    Button(viewModel.isPlaying ? "Stop" : "Play") {
                        viewModel.togglePlay()
                    }
                    .buttonStyle(.bordered)
                }
            }

            // Secondary controls
            HStack(spacing: 12) {
                Button("Overdub") {
                    viewModel.overdub()
                }
                .buttonStyle(.bordered)
                .disabled(!(viewModel.getActiveTrack()?.hasContent ?? false))

                Button("← Track") {
                    viewModel.previousTrack()
                }
                .buttonStyle(.bordered)
                
                Button("Track →") {
                    viewModel.nextTrack()
                }
                .buttonStyle(.bordered)

                Button("Undo") {
                    viewModel.undo()
                }
                .buttonStyle(.bordered)
            }
            
            // Global controls
            HStack(spacing: 12) {
                Button("Play All") {
                    viewModel.playAll()
                }
                .buttonStyle(.borderedProminent)
                
                Button("Stop All") {
                    viewModel.stopAll()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
    }
}
