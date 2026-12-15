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

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(pieces) { piece in
                let b = piece.box
                Image(piece.rawValue).resizable()
                    .frame(width: b.w * k, height: b.h * k)
                    .colorMultiply(Decor.light(part))
                    .offset(x: b.x * k, y: b.y * k)
                    .transition(.opacity.combined(with: .scale(scale: 0.85)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
