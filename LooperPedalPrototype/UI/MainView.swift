import SwiftUI

struct MainView: View {
    @StateObject private var viewModel = LooperViewModel()
    @State private var showingSettings = false

    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                Text("#HabDichLoop")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Spacer()
                
                #if targetEnvironment(simulator)
                Text("📱 DEMO")
                    .font(.caption)
                    .foregroundColor(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.2))
                    .cornerRadius(4)
                #endif
                
                Button("⚙️") {
                    showingSettings = true
                }
                .buttonStyle(.bordered)
            }
            
            ControlPanelView(viewModel: viewModel)
            
            // Permission Banner (nur auf echten Geräten)
            #if !targetEnvironment(simulator)
            PermissionBannerView()
            #endif
            
            Divider()
            
            TrackView(viewModel: viewModel)

            Spacer()
            
            Button("🔄 Reset All") {
                viewModel.resetAll()
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
        }
        .padding()
        .sheet(isPresented: $showingSettings) {
            AudioSettingsView()
        }
    }
}
