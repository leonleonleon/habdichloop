import SwiftUI

struct LEDCircleView: View {
    var isActive: Bool

    var body: some View {
        Circle()
            .fill(isActive ? Color.green : Color.red)
            .frame(width: 24, height: 24)
            .shadow(radius: isActive ? 6 : 0)
            .animation(.easeInOut(duration: 0.3), value: isActive)
    }
}
