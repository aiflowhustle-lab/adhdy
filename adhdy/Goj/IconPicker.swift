import SwiftUI

/// Every icon a goal can wear, with the words a search finds it by (owner, 2026-12-19: "the icons,
/// if we click to change them, should be like this", a screenshot of a full page of icons with a
/// search and a bar of groups at the bottom; the layout idea only, our own inked icons).
enum IconCatalog {
    struct Item: Identifiable, Hashable {
        let icon: String
        let group: Group
        let words: String
        var id: String { icon }
        var name: String { icon.replacingOccurrences(of: "icon-", with: "") }
        var tile: UInt32 { group.tile }
    }

    enum Group: String, CaseIterable, Identifiable {
        case all = "All", body = "Body", home = "Home", mind = "Mind", time = "Time", fun = "Fun"
        var id: String { rawValue }
        var symbol: String {
            switch self {
            case .all: return "square.grid.2x2.fill"
            case .body: return "figure.walk"
            case .home: return "house.fill"
            case .mind: return "brain.head.profile"
            case .time: return "clock.fill"
            case .fun: return "sparkles"
            }
        }
        /// The pale tile a goal's icon sits on, by group.
        var tile: UInt32 {
            switch self {
            case .all, .body: return 0xDDF2FD
            case .home: return 0xFFF2D2
            case .mind: return 0xEEE8FC
            case .time: return 0xE3E6FB
            case .fun: return 0xFFE7E1
            }
        }
    }

    static let all: [Item] = [
        Item(icon: "icon-water", group: .body, words: "water drink glass hydrate"),
        Item(icon: "icon-pills", group: .body, words: "pills meds medicine vitamins"),
        Item(icon: "icon-sneaker", group: .body, words: "sneaker shoe walk run move exercise"),
        Item(icon: "icon-stretch", group: .body, words: "stretch yoga mat move"),
        Item(icon: "icon-coffee", group: .body, words: "coffee tea cup breakfast food eat"),
        Item(icon: "icon-wind", group: .body, words: "wind breathe breath air fresh"),
        Item(icon: "icon-heart", group: .body, words: "heart love self care health"),
        Item(icon: "icon-battery", group: .body, words: "battery energy rest charge tired"),
        Item(icon: "icon-sun", group: .body, words: "sun morning light outside"),
        Item(icon: "icon-moon", group: .body, words: "moon sleep night bed"),
        Item(icon: "icon-curtains", group: .home, words: "curtains window morning light"),
        Item(icon: "icon-laundry", group: .home, words: "laundry clothes basket wash"),
        Item(icon: "icon-boxes", group: .home, words: "boxes tidy clean put away storage"),
        Item(icon: "icon-home", group: .home, words: "home house chores clean"),
        Item(icon: "icon-jar", group: .home, words: "jar kitchen notes"),
        Item(icon: "icon-sprout", group: .home, words: "sprout plant water garden grow"),
        Item(icon: "icon-notebook", group: .mind, words: "notebook journal write diary read book"),
        Item(icon: "icon-thoughts", group: .mind, words: "thoughts think dream idea"),
        Item(icon: "icon-tangle", group: .mind, words: "tangle mind brain dump worry"),
        Item(icon: "icon-sparkle", group: .mind, words: "sparkle calm magic new"),
        Item(icon: "icon-telescope", group: .mind, words: "telescope learn look plan explore"),
        Item(icon: "icon-rain", group: .mind, words: "rain weather mood feel"),
        Item(icon: "icon-cloudsun", group: .mind, words: "cloud sun weather mood day"),
        Item(icon: "icon-star", group: .mind, words: "star goal proud"),
        Item(icon: "icon-alarm", group: .time, words: "alarm wake up morning bed"),
        Item(icon: "icon-clock", group: .time, words: "clock time hour"),
        Item(icon: "icon-hourglass", group: .time, words: "hourglass timer wait minutes"),
        Item(icon: "icon-calendar", group: .time, words: "calendar plan date week"),
        Item(icon: "icon-checklist", group: .time, words: "checklist list tasks todo plan"),
        Item(icon: "icon-tabs", group: .time, words: "tabs computer work screen browser"),
        Item(icon: "icon-target", group: .time, words: "target focus goal aim"),
        Item(icon: "icon-phone", group: .time, words: "phone screen time call"),
        Item(icon: "icon-chat", group: .fun, words: "chat talk text message friend call"),
        Item(icon: "icon-gift", group: .fun, words: "gift present treat birthday"),
        Item(icon: "icon-map", group: .fun, words: "map travel trip outside walk"),
        Item(icon: "icon-medal", group: .fun, words: "medal win reward"),
        Item(icon: "icon-trophy", group: .fun, words: "trophy win reward"),
        Item(icon: "icon-coin", group: .fun, words: "coin money save budget pay"),
        Item(icon: "icon-paw", group: .fun, words: "paw cat pet mei"),
    ]

    static func tile(for icon: String) -> UInt32? { all.first { $0.icon == icon }?.tile }
}

/// "Change icon": a full page of the icons, a search and a bar of groups at the bottom.
struct IconPickerView: View {
    let current: String
    let onPick: (String, UInt32) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var group: IconCatalog.Group = .all
    @FocusState private var searching: Bool

    private var shown: [IconCatalog.Item] {
        let words = search.lowercased().trimmingCharacters(in: .whitespaces)
        return IconCatalog.all.filter { item in
            (group == .all || item.group == group) && (words.isEmpty || item.words.contains(words))
        }
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 5)

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Button {
                        Haptics.tap()
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color(hex: 0xF2F4FA)))
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel("Back")
                    .padding(.top, 8)

                    Text("Change icon")
                        .font(Theme.font(34, .black))
                        .foregroundStyle(Theme.ink)
                        .padding(.top, 14)

                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Theme.muted)
                        TextField("Search", text: $search)
                            .font(Theme.font(17, .semibold))
                            .foregroundStyle(Theme.ink)
                            .focused($searching)
                            .submitLabel(.search)
                            .autocorrectionDisabled()
                        if !search.isEmpty {
                            Button { search = "" } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.muted.opacity(0.6))
                            }
                            .accessibilityLabel("Clear the search")
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 50)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(hex: 0xF2F4FA)))
                    .padding(.top, 18)
                    .padding(.bottom, 20)

                    if shown.isEmpty {
                        Text("No icon for that yet. Try another word.")
                            .font(Theme.font(15, .semibold))
                            .foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    } else {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(shown) { item in tile(item) }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 120)
            }
            .scrollDismissesKeyboard(.immediately)

            groupBar
                .padding(.top, 34)
                .padding(.bottom, 10)
                .frame(maxWidth: .infinity)
                // The icons fade out before the bar, so it never sits on top of a row.
                .background(
                    LinearGradient(stops: [.init(color: .white.opacity(0), location: 0), .init(color: .white, location: 0.36)],
                                   startPoint: .top, endPoint: .bottom)
                        .ignoresSafeArea(edges: .bottom)
                        .allowsHitTesting(false)
                )
        }
        .overlay(alignment: .top) { StatusBarCover(top: .white) }
        .background(Color.white.ignoresSafeArea())
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: group)
    }

    private func tile(_ item: IconCatalog.Item) -> some View {
        let picked = item.icon == current
        return Button {
            Haptics.tap()
            onPick(item.icon, item.tile)
            dismiss()
        } label: {
            Image(item.icon)
                .resizable()
                .scaledToFit()
                .padding(13)
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(picked ? Color(hex: item.tile) : Color(hex: 0xF5F7FB)))
                .overlay {
                    if picked {
                        RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.action, lineWidth: 2.5)
                    }
                }
        }
        .buttonStyle(PressScale())
        .accessibilityLabel(item.name)
        .accessibilityAddTraits(picked ? .isSelected : [])
    }

    /// The groups, as a frosted bar at the bottom.
    private var groupBar: some View {
        HStack(spacing: 2) {
            ForEach(IconCatalog.Group.allCases) { g in
                Button {
                    Haptics.tap()
                    group = g
                } label: {
                    Image(systemName: g.symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(group == g ? Theme.action : Theme.muted)
                        .frame(width: 48, height: 44)
                        .background {
                            if group == g { Capsule().fill(.white).shadow(color: Theme.action.opacity(0.15), radius: 6, y: 2) }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(g.rawValue)
                .accessibilityAddTraits(group == g ? .isSelected : [])
            }
        }
        .padding(5)
        .background(Capsule().fill(.ultraThinMaterial))
        .background(Capsule().fill(Color(hex: 0xEEF1F8).opacity(0.7)))
    }
}
