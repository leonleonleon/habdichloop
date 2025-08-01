import SwiftUI

struct TrackLEDView: View {
    let isActive: Bool
    let trackNumber: Int

    var body: some View {
        VStack(spacing: 4) {
            LEDCircleView(isActive: isActive)
            Text("Track \(trackNumber)")
                .font(.caption)
        }
    }
}
