import SwiftUI

// MARK: - Room decor (owner's pack 24, 2026-12-15)

/// Twelve pieces for Mei's room, four for each of three spots; one per spot at a time. Each picture
/// was drawn on the room's 1206 x 2400 canvas in its place and cropped by me to its own box (`box`),
/// so it lays straight onto the room. Bought with stars in the decorating screen (`DecorateView`).
enum Decor: String, CaseIterable, Identifiable {
    case wallFish = "DecorWallFish", wallGarland = "DecorWallGarland", wallMoon = "DecorWallMoon", wallPhoto = "DecorWallPhoto"
    case leftLights = "DecorLeftLights", leftShelf = "DecorLeftShelf", leftPaw = "DecorLeftPaw", leftClock = "DecorLeftClock"
    case floorPlant = "DecorFloorPlant", floorBeanbag = "DecorFloorBeanbag", floorBooks = "DecorFloorBooks", floorCatTree = "DecorFloorCatTree"

    enum Spot: String, CaseIterable {
        case wall, left, floor
        var title: String {
            switch self {
            case .wall: return "Wall"
            case .left: return "By the window"
            case .floor: return "Floor"
            }
        }
        var pieces: [Decor] { Decor.allCases.filter { $0.spot == self } }
    }

    var id: String { rawValue }

    var spot: Spot {
        switch self {
        case .wallFish, .wallGarland, .wallMoon, .wallPhoto: return .wall
        case .leftLights, .leftShelf, .leftPaw, .leftClock: return .left
        default: return .floor
        }
    }

    var name: String {
        switch self {
        case .wallFish: return "Fish poster"
        case .wallGarland: return "Star bunting"
        case .wallMoon: return "Moon light"
        case .wallPhoto: return "Mei's photo"
        case .leftLights: return "Fairy lights"
        case .leftShelf: return "Succulent shelf"
        case .leftPaw: return "Paw poster"
        case .leftClock: return "Cat clock"
        case .floorPlant: return "Big plant"
        case .floorBeanbag: return "Beanbag"
        case .floorBooks: return "Book stack"
        case .floorCatTree: return "Cat tree"
        }
    }

    var price: Int {
        switch self {
        case .wallPhoto, .leftPaw, .wallGarland: return 40
        case .wallFish, .leftLights, .leftShelf, .floorPlant: return 60
        case .wallMoon, .leftClock, .floorBooks: return 80
        case .floorBeanbag, .floorCatTree: return 100
        }
    }

    struct Box { let x, y, w, h: CGFloat }

    /// Where the cropped picture sits, in pixels of the 1206 x 2400 room.
    var box: Box {
        switch self {
        case .floorBeanbag: return Box(x: 124, y: 1717, w: 222, h: 173)
        case .floorBooks: return Box(x: 138, y: 1614, w: 196, h: 272)
        case .floorCatTree: return Box(x: 134, y: 1638, w: 204, h: 248)
        case .floorPlant: return Box(x: 126, y: 1612, w: 208, h: 274)
        case .leftClock: return Box(x: 154, y: 1002, w: 134, h: 252)
        case .leftLights: return Box(x: 52, y: 1040, w: 338, h: 122)
        case .leftPaw: return Box(x: 121, y: 1012, w: 200, h: 228)
        case .leftShelf: return Box(x: 100, y: 1036, w: 244, h: 204)
        case .wallFish: return Box(x: 868, y: 1182, w: 214, h: 222)
        case .wallGarland: return Box(x: 806, y: 1212, w: 338, h: 127)
        case .wallMoon: return Box(x: 855, y: 1180, w: 240, h: 240)
        case .wallPhoto: return Box(x: 874, y: 1193, w: 202, h: 213)
        }
    }

    /// The pieces are drawn lit by day; the other times of day dim them to sit in the room's light.
    static func light(_ part: DayPart) -> Color {
        switch part {
        case .morning: return Color(hex: 0xFFF3E6)
        case .day: return .white
        case .sunset: return Color(hex: 0xEED9EA)
        case .night: return Color(hex: 0x7E86C4)
        }
    }
}

/// The placed pieces, drawn over the room picture at `k` points per pixel.
struct RoomDecorLayer: View {
    var pieces: [Decor]
    var part: DayPart
    var k: CGFloat
    /// The room shop: a piece's number going up makes it swing or squash. Nil keeps the pieces still.
    var beats: [Decor: Int]? = nil

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(pieces) { piece in
                let b = piece.box
                Group {
                    if let beats {
                        picture(piece).modifier(RoomJiggle(stands: piece.spot == .floor, beat: beats[piece] ?? 0))
                    } else {
                        picture(piece)
                    }
                }
                    .offset(x: b.x * k, y: b.y * k)
                    .transition(.asymmetric(insertion: beats == nil ? .opacity.combined(with: .scale(scale: 0.85)) : .identity,      // in the shop it has just flown in
                                            removal: beats == nil ? .opacity : .offset(y: 26).combined(with: .opacity)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private extension RoomDecorLayer {
    func picture(_ piece: Decor) -> some View {
        Image(piece.rawValue).resizable()
            .frame(width: piece.box.w * k, height: piece.box.h * k)
            .colorMultiply(Decor.light(part))
    }
}

// MARK: - The whole room, standing still

/// The finished room as one still picture, for the room shop and the shared card: the base, what is
/// put up, and the pieces Home moves by itself (clouds in the window, its frame, the clock's hands,
/// the lantern and the jar) at rest. Until 2026-12-16 those two drew the base alone, so the window
/// had no frame and the lantern and the jar were missing. Places are `RoomLayers`' own (HomeView).
struct StillRoom: View {
    var pieces: [Decor]
    var part: DayPart
    var k: CGFloat
    var beats: [Decor: Int]? = nil

    private var name: String { "GojRoom" + part.rawValue.capitalized }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image(name + "Base").resizable()
                .frame(width: 1206 * k, height: 2400 * k)
            RoomDecorLayer(pieces: pieces, part: part, k: k, beats: beats)
                .animation(.easeOut(duration: 0.25), value: pieces)
            Image(name + "Clouds").resizable()
                .frame(width: 672 * k, height: 224 * k)
                .offset(x: -103 * k)
                .frame(width: 224 * k, height: 224 * k, alignment: .topLeading)
                .clipShape(Circle())
                .offset(x: 103 * k, y: 1296 * k)
            piece("Window", x: 60, y: 1232, w: 312, h: 327)
            RoomClockHands(now: Date(), part: part, k: k)
            piece("Lantern", x: 528, y: 1252, w: 150, h: 165)
            piece("Jar", x: 1042, y: 1456, w: 72, h: 99)
        }
        .frame(width: 1206 * k, height: 2400 * k, alignment: .topLeading)
    }

    private func piece(_ layer: String, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat) -> some View {
        Image(name + layer).resizable()
            .frame(width: w * k, height: h * k)
            .offset(x: x * k, y: y * k)
    }
}

/// The alarm clock's hands at the given time, as in the drawing: centre (900, 1640), long 20 px,
/// short 16 px, 4 px thick, round ends. Home and `StillRoom` both draw them.
struct RoomClockHands: View {
    var now: Date
    var part: DayPart
    var k: CGFloat

    var body: some View {
        let c = Calendar.current.dateComponents([.hour, .minute], from: now)
        let minute = Double(c.minute ?? 0), hour = Double((c.hour ?? 0) % 12) + minute / 60
        Canvas { ctx, _ in
            let centre = CGPoint(x: 30 * k, y: 30 * k)
            for (turn, length) in [(minute / 60, 20.0), (hour / 12, 16.0)] {
                let a = turn * 2 * .pi
                var hand = Path()
                hand.move(to: centre)
                hand.addLine(to: CGPoint(x: centre.x + sin(a) * length * k, y: centre.y - cos(a) * length * k))
                ctx.stroke(hand, with: .color(Color(hex: 0x1E2147).opacity(part == .night ? 0.75 : 1)),
                           style: StrokeStyle(lineWidth: 4 * k, lineCap: .round))
            }
        }
        .frame(width: 60 * k, height: 60 * k)            // just the clock's face, not the whole room
        .offset(x: 870 * k, y: 1610 * k)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
