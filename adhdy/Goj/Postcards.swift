import SwiftUI

/// Postcards (owner's ten pictures, 2026-12-09, design/goj-postcards, 900 x 600): Goj sends one from
/// every trip. It shows in the trip moment, then lives under the souvenir shelf; a tap opens it big,
/// with a picture to share. A postcard arrives with its souvenir (`HabitStore.souvenirs`).
extension Souvenir {
    var postcard: String { asset.replacingOccurrences(of: "Souvenir", with: "Postcard") }
    /// 1 for the first trip.
    var trip: Int { (Souvenir.all.firstIndex(of: self) ?? 0) + 1 }
}

/// The postcard in its white frame, with the place written under the picture.
struct PostcardCard: View {
    var souvenir: Souvenir

    var body: some View {
        VStack(spacing: 0) {
            Image(souvenir.postcard)
                .resizable()
                .aspectRatio(1.5, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            HStack(alignment: .firstTextBaseline) {
                Text(souvenir.place)
                    .font(Theme.font(17, .heavy, scales: false))
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 8)
                Text("Trip \(souvenir.trip)")
                    .font(Theme.font(13, .bold, scales: false))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 4)
            .padding(.top, 9)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Postcard from \(souvenir.place)")
    }
}

/// The postcards above the souvenir shelves: one row to swipe through, the ones not yet sent as
/// pale cards.
struct PostcardRow: View {
    var have: Int
    var open: (Souvenir) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(alignment: .top, spacing: 12) {
            ForEach(Array(Souvenir.all.enumerated()), id: \.element.id) { i, souvenir in
              Group {
                if i < have {
                    Button {
                        Haptics.tap()
                        open(souvenir)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Image(souvenir.postcard)
                                .resizable()
                                .aspectRatio(1.5, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            Text(souvenir.place)
                                .font(Theme.font(13, .heavy))
                                .foregroundStyle(Theme.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .padding(.leading, 4)
                        }
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel("Postcard from \(souvenir.place)")
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color(hex: 0xEEF1FB))
                            .aspectRatio(1.5, contentMode: .fit)
                            .overlay(Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                                .frame(width: 26).foregroundStyle(Color(hex: 0xD5DCF7)))
                        Text("Trip \(i + 1)")
                            .font(Theme.font(13, .heavy))
                            .foregroundStyle(Theme.muted)
                            .padding(.leading, 4)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Trip \(i + 1), no postcard yet")
                }
              }
              .frame(width: 186)
            }
          }
          .padding(.horizontal, 2)
        }
        .scrollClipDisabled()
    }
}

/// The picture that gets shared: the framed postcard on the periwinkle.
private struct PostcardPoster: View {
    var souvenir: Souvenir
    var body: some View {
        VStack(spacing: 14) {
            PostcardCard(souvenir: souvenir)
            Text("A postcard from Mei")
                .font(Theme.font(15, .heavy, scales: false))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 24)
        .padding(.top, 28)
        .padding(.bottom, 20)
        .frame(width: 390)
        .background(LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom))
    }
}

/// One postcard, big.
struct PostcardView: View {
    let souvenir: Souvenir
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popped = false
    @State private var poster: URL?

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 17, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(.white.opacity(0.22)))
                    }
                    .accessibilityLabel("Close")
                    Spacer()
                    if let poster {
                        ShareLink(item: poster, preview: SharePreview("A postcard from Mei", image: Image(souvenir.postcard))) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 48, height: 44)
                                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white.opacity(0.22)))
                        }
                        .accessibilityLabel("Share this postcard")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)

                Spacer(minLength: 12)
                PostcardCard(souvenir: souvenir)
                    .shadow(color: Color(hex: 0x1E2F7A).opacity(0.2), radius: 18, x: 0, y: 10)
                    .rotationEffect(.degrees(reduceMotion ? 0 : -2))
                    .scaleEffect(popped || reduceMotion ? 1 : 0.85)
                    .padding(.horizontal, 22)
                HStack(spacing: 14) {
                    Image(souvenir.asset)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 44, height: 44)
                        .frame(width: 66, height: 66)
                        .background(Circle().fill(.white.opacity(0.2)))
                        .overlay(Circle().strokeBorder(.white.opacity(0.3), lineWidth: 1))
                        .accessibilityHidden(true)
                    Text(MeiPronoun.current == nil ? "\(MeiName.shown) was here, and brought this back." : "\(MeiName.shown) was here. \(MeiPronoun.subject) brought this back for you.")
                        .font(Theme.font(17, .bold))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 30)
                .padding(.top, 30)
                Spacer(minLength: 12)

                Button {
                    Haptics.tap()
                    dismiss()
                } label: {
                    Text("Nice")
                        .font(Theme.font(19, .heavy))
                        .foregroundStyle(Theme.action)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(Capsule().fill(.white))
                }
                .buttonStyle(PressScale())
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.65).delay(0.1)) { popped = true }
            let renderer = ImageRenderer(content: PostcardPoster(souvenir: souvenir))
            renderer.scale = 3
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("Postcard from \(souvenir.place).png")
            if let data = renderer.uiImage?.pngData(), (try? data.write(to: file, options: .atomic)) != nil { poster = file }
        }
    }
}
