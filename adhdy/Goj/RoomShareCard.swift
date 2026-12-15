import SwiftUI

/// A picture of your room with Mei and your streak, to send to a friend (owner picked
/// "share your room", 2026-12-15). Made on the phone by `ImageRenderer`; nothing leaves the phone
/// unless the person shares it themselves. Shared from the room screen's share button.
struct RoomShareCard: View {
    var pieces: [Decor]
    var worn: [OutfitID]
    var streak: Int
    var name: String
    private let part = DayPart.day
    private let width: CGFloat = 360

    var body: some View {
        let k = (width - 28) / 1206
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                Image("GojRoomDayBase").resizable()
                    .frame(width: 1206 * k, height: 2400 * k)
                RoomDecorLayer(pieces: pieces, part: part, k: k)
                    .frame(width: 1206 * k, height: 2400 * k)
                GojDressed(wearing: worn)
                    .frame(width: 510 * k * 1.06, height: 540 * k * 1.06)
                    .offset(x: (603 - 270) * k, y: 1350 * k)
            }
            .offset(y: -960 * k)
            .frame(width: 1206 * k, height: 980 * k, alignment: .topLeading)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(name.isEmpty ? "My Mei's room" : "\(name)'s room")
                        .font(Theme.font(22, .black, scales: false))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    Text(streak == 1 ? "1 day streak with Mei" : "\(streak) day streak with Mei")
                        .font(Theme.font(15, .heavy, scales: false))
                        .foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                Image("SplashCat").resizable().scaledToFit()
                    .frame(width: 34, height: 34)
                    .padding(7)
                    .background(Circle().fill(Theme.peri))
            }
            .padding(.horizontal, 6)
            .padding(.top, 14)
            .padding(.bottom, 4)
        }
        .padding(14)
        .frame(width: width)
        .background(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(.white))
        .padding(24)
        .background(LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom))
    }

    /// Writes the card as a PNG in the temporary folder for sharing.
    @MainActor
    static func file(store: HabitStore) -> URL? {
        let name = UserDefaults.standard.string(forKey: "goj.profileName") ?? ""
        let card = RoomShareCard(pieces: store.roomDecor, worn: store.worn, streak: store.streak, name: name)
            .environmentObject(store)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Mei's room.png")
        guard let data = renderer.uiImage?.pngData(), (try? data.write(to: url, options: .atomic)) != nil else { return nil }
        return url
    }
}
