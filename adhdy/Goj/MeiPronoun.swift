import SwiftUI

/// She or he, picked in the welcome under the colour cards and in Settings (owner, 2026-12-15:
/// "Mei can be he or she, we will add it on onboarding"). Saved as `goj.pronoun`; with no pick
/// yet (older installs) the lines stay neutral, as they were. Only lines that would otherwise
/// say "Mei" twice or "the head" use it; most lines just say Mei.
enum MeiPronoun: String, CaseIterable, Identifiable {
    case she, he, they      // "they" added 2026-12-19 after the onboarding review

    static let key = "goj.pronoun"
    var id: String { rawValue }
    var label: String {
        switch self { case .she: return "She"; case .he: return "He"; case .they: return "They" }
    }

    static var current: MeiPronoun? {
        UserDefaults.standard.string(forKey: key).flatMap(MeiPronoun.init(rawValue:))
    }

    /// "She" / "He", or "Mei" with no pick.
    static var subject: String { current?.label ?? "\(MeiName.shown)" }
    /// "her" / "his", or `neutral` with no pick ("the" for "on the head").
    static func possessive(or neutral: String) -> String {
        guard let p = current else { return neutral }
        switch p { case .she: return "her"; case .he: return "his"; case .they: return "their" }
    }
}

/// Two pills, She and He, in the welcome's and Settings' style.
struct PronounPicker: View {
    @AppStorage(MeiPronoun.key) private var raw = ""
    var onWhite = true

    var body: some View {
        HStack(spacing: 10) {
            ForEach(MeiPronoun.allCases) { p in
                let on = raw == p.rawValue
                Button {
                    Haptics.tap()
                    raw = p.rawValue
                } label: {
                    Text(p.label)
                        .font(Theme.font(17, .heavy, scales: false))
                        .foregroundStyle(on ? .white : Theme.ink)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(Capsule().fill(on ? GojoColor.orange : Theme.periWash))
                }
                .buttonStyle(PressScale())
                .accessibilityLabel(p.label)
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
    }
}
