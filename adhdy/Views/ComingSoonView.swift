import SwiftUI

/// Placeholder for tabs that land in later build steps.
struct ComingSoonView: View {
    var title: String
    var icon: String
    var note: String

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 48, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(title)
                    .font(Theme.title())
                    .foregroundStyle(Theme.ink)
                Text(note)
                    .font(Theme.body())
                    .foregroundStyle(Theme.inkSoft)
                    .multilineTextAlignment(.center)
            }
            .padding(32)
        }
    }
}
