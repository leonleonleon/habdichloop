import SwiftUI

struct TrackView: View {
    @ObservedObject var viewModel: LooperViewModel

    var body: some View {
        VStack(spacing: 16) {
            Text("🎛 Track Controls")
                .font(.headline)

            ForEach(0..<viewModel.tracks.count, id: \.self) { index in
                HStack(spacing: 12) {
                    // LED for selected track
                    LEDCircleView(isActive: index == viewModel.currentTrackIndex)
                    
                    // Track status LED
                    LEDCircleView(isActive: viewModel.tracks[index].hasContent)
                        .overlay(
                            Text("📀")
                                .font(.caption2)
                                .opacity(viewModel.tracks[index].hasContent ? 1 : 0)
                        )

                    VStack(alignment: .leading) {
                        HStack {
                            Text("Track \(index + 1)")
                                .font(.subheadline)
                            
                            Spacer()
                            
                            if viewModel.tracks[index].isRecording {
                                Text("🔴 REC")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            } else if viewModel.tracks[index].isPlaying {
                                Text("▶️ PLAY")
                                    .font(.caption)
                                    .foregroundColor(.green)
                            }
                        }

                        Slider(value: Binding(
                            get: {
                                index < viewModel.volumeLevels.count ? viewModel.volumeLevels[index] : 1.0
                            },
                            set: { newValue in
                                if index < viewModel.volumeLevels.count {
                                    viewModel.volumeLevels[index] = newValue
                                }
                                // TODO: Apply volume to actual track
                                viewModel.tracks[index].volume = newValue
                            }
                        ), in: 0...1)
                    }
                    
                    Button(action: {
                        viewModel.switchToTrack(index)
                    }) {
                        Text("SELECT")
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(index == viewModel.currentTrackIndex ? Color.blue : Color.gray)
                            .foregroundColor(.white)
                            .cornerRadius(4)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(index == viewModel.currentTrackIndex ? Color.blue.opacity(0.1) : Color.clear)
                .cornerRadius(8)
            }
        }
        .padding()
    }
}
