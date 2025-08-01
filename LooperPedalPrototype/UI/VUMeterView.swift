import SwiftUI

struct VUMeterView: View {
    @ObservedObject var audioEngine = AudioEngineManager.shared
    
    var body: some View {
        VStack(spacing: 8) {
            // Input level meter
            HStack {
                Text("INPUT")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                // VU Meter bars
                HStack(spacing: 2) {
                    ForEach(0..<20, id: \.self) { index in
                        Rectangle()
                            .fill(meterColor(for: index))
                            .frame(width: 4, height: 16)
                            .opacity(audioEngine.inputLevel > Float(index) * 0.05 ? 1.0 : 0.3)
                    }
                }
                
                Spacer()
                
                // Monitor toggle
                Button(action: {
                    audioEngine.toggleMonitoring()
                }) {
                    Image(systemName: audioEngine.isMonitoring ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.caption)
                        .foregroundColor(audioEngine.isMonitoring ? .green : .gray)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.systemGray6))
            .cornerRadius(8)
            
            // Input level text
            HStack {
                Text("Level: \(Int(audioEngine.inputLevel * 100))%")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                if audioEngine.isMonitoring {
                    Text("🎧 MONITORING")
                        .font(.caption2)
                        .foregroundColor(.green)
                }
            }
        }
    }
    
    private func meterColor(for index: Int) -> Color {
        let level = Float(index) * 0.05
        
        if level < 0.6 {
            return .green
        } else if level < 0.8 {
            return .yellow
        } else {
            return .red
        }
    }
}

#Preview {
    VUMeterView()
        .padding()
}
