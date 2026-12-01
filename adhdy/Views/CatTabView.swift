import SwiftUI

/// Your cat: rename it and pick its fur color. Outfits and the shop arrive in step 5.
struct CatTabView: View {
    @Bindable var cat: Cat
    @AppStorage("adhdy.didOnboard") private var didOnboard = false

    private let columns = [GridItem(.adaptive(minimum: 88), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    CatAvatar(furColor: cat.furColor, mood: .happy, size: 200)
                        .padding(.top, 8)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Name")
                            .font(Theme.body(15))
                            .foregroundStyle(Theme.inkSoft)
                        TextField("Your cat's name", text: $cat.name)
                            .font(Theme.title(22))
                            .foregroundStyle(Theme.ink)
                            .textInputAutocapitalization(.words)
                            .submitLabel(.done)
                    }
                    .card()

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Fur color")
                            .font(Theme.body(15))
                            .foregroundStyle(Theme.inkSoft)
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(FurColor.allCases) { color in
                                furButton(color)
                            }
                        }
                    }
                    .card()

                    #if DEBUG
                    Button("Replay onboarding") { didOnboard = false }
                        .font(Theme.body(15))
                        .foregroundStyle(Theme.inkSoft)
                        .padding(.top, 8)
                    #endif
                }
                .padding(20)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Your cat")
        }
    }

    private func furButton(_ color: FurColor) -> some View {
        let selected = cat.furColor == color
        return Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                cat.furColor = color
            }
        } label: {
            VStack(spacing: 6) {
                CatAvatar(furColor: color, mood: .okay, size: 56)
                Text(color.name)
                    .font(Theme.body(12))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if color.isPremium {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Color(red: 0.95, green: 0.7, blue: 0.2))
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(selected ? Theme.background : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(selected ? Theme.ink : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(color.name + (color.isPremium ? ", premium" : ""))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
