import SwiftUI

/// Mei Plus: one piece at half price every day, in the closet and in Mei's room (owner, 2026-12-22,
/// after Finch Plus). Only among pieces sold for stars and not owned yet. The day picks it, the
/// same all day; once it is bought there is none until tomorrow. Nothing counts down.
enum ShopDeal {
    static func half(_ price: Int) -> Int { (price + 1) / 2 }

    /// The first of the ones not owned, in an order that is new every day.
    static func pick<P>(_ pieces: [P], id: (P) -> String, day: String) -> P? {
        pieces.min { order(id($0), day) < order(id($1), day) }
    }

    /// FNV-1a: Swift's own hash changes with every launch.
    private static func order(_ id: String, _ day: String) -> UInt64 {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for b in "\(day)|\(id)".utf8 { h = (h ^ UInt64(b)) &* 0x0000_0100_0000_01b3 }
        // The day alone barely moves the low bits: mix once more.
        h ^= h >> 33; h = h &* 0xff51_afd7_ed55_8ccd; h ^= h >> 33
        return h
    }

    static let closetKey = "goj.deal.closet", roomKey = "goj.deal.room"
}

/// In the place of the buy bar while nothing is tried on. A tap tries the piece on.
struct DealBar: View {
    var image: String
    var tile: Color
    var name: String
    var price: Int
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(image).resizable().scaledToFit()
                    .frame(width: 30, height: 30)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(tile))
                VStack(alignment: .leading, spacing: 0) {
                    Text("Half price today")
                        .font(Theme.font(13, .heavy, scales: false))
                        .foregroundStyle(Theme.action)
                    Text(name)
                        .font(Theme.font(16, .black, scales: false))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 6)
                HStack(spacing: 5) {
                    Text("\(price)")
                        .font(Theme.font(14, .heavy, scales: false))
                        .strikethrough()
                        .foregroundStyle(Theme.muted)
                    GlossyIcon(name: "glossy-star", size: 18)
                    Text("\(ShopDeal.half(price))")
                        .font(Theme.font(18, .black, scales: false))
                        .foregroundStyle(Theme.ink)
                }
                .padding(.horizontal, 14)
                .frame(height: 40)
                .background(Capsule().fill(Theme.periWash))
            }
            .padding(.leading, 8)
            .padding(.trailing, 9)
            .frame(height: 58)
            .background(Capsule().fill(.white))
            .contentShape(Capsule())
        }
        .buttonStyle(PressScale())
        .padding(.horizontal, 18)
        .transition(.shopBar)
        .accessibilityLabel("Half price today: \(name), \(ShopDeal.half(price)) stars instead of \(price). Tap to try it.")
    }
}
