import SwiftUI

/// How Mei reacts in the closet and the room shop (owner, 2026-12-15: "make it interactive when you
/// buy and equip"): a short act and eyes that settle back to standing. Trying a piece on: wide eyes
/// and a little jump. Wearing or putting up something owned: a cheer. Buying: a dance, then proud,
/// with confetti and hearts. Taking things off: a stretch. Tapping Mei: happy eyes or a wink, and
/// hearts. Reduce Motion: only the faces change.
struct ShopReaction {
    var act: GojHomeRig.Act = .stand
    var eyes: GojHomeRig.Eyes = .open
    var happy = false
    var blush: Bool { act == .shy }
    var id = 0                       // bumps on every new reaction, so an old timer can't undo a new one

    mutating func set(_ act: GojHomeRig.Act, _ eyes: GojHomeRig.Eyes, happy: Bool = false) {
        self.act = act; self.eyes = eyes; self.happy = happy; id += 1
    }
}

extension ShopReaction {
    /// Plays a reaction for a while, then settles Mei back to standing.
    static func play(_ binding: Binding<ShopReaction>, _ steps: [(GojHomeRig.Act, GojHomeRig.Eyes, Bool, Double)],
                     reduceMotion: Bool) {
        var delay = 0.0
        binding.wrappedValue.id += 1
        let run = binding.wrappedValue.id
        for (act, eyes, happy, seconds) in steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                guard binding.wrappedValue.id == run else { return }
                binding.wrappedValue.act = reduceMotion ? .stand : act
                binding.wrappedValue.eyes = eyes
                binding.wrappedValue.happy = happy
            }
            delay += seconds
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard binding.wrappedValue.id == run else { return }
            binding.wrappedValue.act = .stand
            binding.wrappedValue.eyes = .open
            binding.wrappedValue.happy = false
        }
    }
}

/// Three small hearts rising from Mei and fading out, each time `trigger` changes.
struct RisingHearts: View {
    var trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var up = false

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: "heart.fill")
                    .font(.system(size: [18, 24, 16][i], weight: .bold))
                    .foregroundStyle(Color(hex: [0xFF8FB8, 0xFF6FA5, 0xFFB0CC][i]))
                    .offset(x: [-46, 6, 50][i], y: up ? -70 - CGFloat(i) * 14 : 0)
                    .opacity(up ? 0 : (trigger > 0 ? 1 : 0))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) {
            guard !reduceMotion else { return }
            up = false
            withAnimation(.easeOut(duration: 1.1)) { up = true }
        }
        .opacity(reduceMotion ? 0 : 1)
    }
}
