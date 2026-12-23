import SwiftUI

// Me's calm look (owner, 2026-12-09, after comparing Me with a settings screen they liked): a pale
// periwinkle sky fading to near white, navy type, one Goj peeking over the profile card, one
// coloured banner, soft tiles, and plain grouped lists. Every value is real saved state.

/// What Me shows about the person, worked out from the store in one place.
struct MeFacts {
    let store: HabitStore

    /// Where Mei has got to, by its name (it was a level until 2026-12-23).
    var place: String {
        let trips = min(store.tripIndex, Souvenir.all.count)
        return trips == 0 ? "On the way to \(Souvenir.all[0].place)" : "\(MeiName.shown) reached \(Souvenir.all[trips - 1].place)"
    }
    /// The Quests tile: whether there is something to do, never a count.
    var quests: String { store.turnsLeft() > 0 ? "Ready" : store.waitingShown.isEmpty ? "Tomorrow" : "Waiting" }
    var daysWithGoj: Int {
        let cal = Calendar.current
        let d = cal.dateComponents([.day], from: cal.startOfDay(for: store.startDate), to: cal.startOfDay(for: Date())).day ?? 0
        return max(1, d + 1)
    }
    var pawsEarned: Int { store.pawsEver }
    var bestTime: String? {
        let cal = Calendar.current
        let since = cal.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        var counts: [String: Int] = [:]
        for c in store.completions where c.date >= since {
            let hour = cal.component(.hour, from: c.date)
            counts[hour < 12 ? "Mornings" : (hour < 17 ? "Afternoons" : "Evenings"), default: 0] += 1
        }
        return counts.max { $0.value < $1.value }?.key
    }
    var tickedThisWeek: Int { store.ticks(inWeekOf: Date()).count }
    var questsFound: Int {
        Set(store.choreLogs.map(\.chore)).reduce(into: Set<Int>()) { found, name in
            if let i = Chore.index(named: name) { found.insert(i) }
        }.count
    }
}

enum MeLook {
    static let pageTop = Color(hex: 0xC3CFFF)
    static let pageMid = Color(hex: 0xDDE3FC)
    static let pageBottom = Color(hex: 0xEEF0F8)
    static let section = Color(hex: 0x6B7594)        // grey section titles on the pale page (4.6:1)
    static let tileTop = Color(hex: 0xD6DEFF)
    static let tileBottom = Color(hex: 0xE9EDFF)
    static let titleBlue = Theme.action      // big type on the pale cards
}

/// The pale sky behind Me.
struct MeSky: View {
    var body: some View {
        LinearGradient(stops: [.init(color: MeLook.pageTop, location: 0),
                               .init(color: MeLook.pageMid, location: 0.22),
                               .init(color: MeLook.pageBottom, location: 0.5)],
                       startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

/// A plain white card with no shadow, for the pale page.
extension View {
    func meSoftCard(radius: CGFloat = 32) -> some View {
        background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(.white))
    }
}

/// A grey section title, like "Settings".
struct MeSectionTitle: View {
    var text: String
    var body: some View {
        Text(text)
            .font(Theme.font(20, .heavy))
            .foregroundStyle(MeLook.section)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 38)
            .padding(.top, 30)
            .padding(.bottom, 12)
    }
}

// MARK: - Profile

/// The profile card, with Goj standing in it.
struct MeProfileCard: View {
    @EnvironmentObject private var store: HabitStore
    var name: String
    /// A new `playID` makes Mei act out `steps`.
    var playID = 0
    var steps: [(GojPet.Face, Double)] = []
    var action: () -> Void

    var body: some View {
        let facts = MeFacts(store: store)
        Button(action: action) {
            HStack(spacing: 16) {
                Color.clear.frame(width: Phone.small ? 104 : 102, height: 104)     // Mei stands here, drawn on top; room for the swinging sunglasses
                VStack(alignment: .leading, spacing: 6) {
                    Text(name.isEmpty ? "Friend" : name)
                        .font(Theme.font(28, .black))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .id(name)
                        .transition(.asymmetric(insertion: .scale(scale: 0.6, anchor: .leading).combined(with: .opacity), removal: .identity))
                        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: name)
                    Text(facts.place)
                        .font(Theme.font(15, .heavy))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                MeArrow()
            }
            .padding(.horizontal, 22)
            .frame(minHeight: 124)
            .meSoftCard(radius: 44)
        }
        .buttonStyle(PressScale())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name.isEmpty ? "Friend" : name). \(facts.place)")
        .accessibilityHint("Changes your name")
        .accessibilityAddTraits(.isButton)
        .overlay(alignment: .leading) {
            // The whole Goj, in his coat and clothes, standing inside the card (owner, 2026-12-11:
            // no circle). He is Home's Goj: he blinks and looks around, and a tap pets him; the
            // rest of the card still opens the name sheet.
            GojPet(cheering: false, playID: playID, playSteps: steps, playHop: true, wearing: store.worn)
                .frame(width: 100, height: 106)
                .padding(.leading, 16)
                .offset(y: 4)        // room above his ears, so his hop stays inside the card
        }
    }
}

/// The small grey chevron at the end of a row.
struct MeArrow: View {
    var colour: Color = Color(hex: 0xA3A9BF)
    var body: some View {
        SVGShape(d: "M9 5l7 7-7 7", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
            .stroke(colour, style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))
            .frame(width: 18, height: 18)
            .accessibilityHidden(true)
    }
}

// MARK: - Streak banner

/// The one coloured block on Me: the streak. Goj waved from its corner until the owner had
/// him taken off (2026-12-11).
struct MeStreakBanner: View {
    @EnvironmentObject private var store: HabitStore
    var shine = 0
    /// The streak this page last counted up to, so it runs only when there is something new.
    private static var counted = 0

    var body: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: 26)
            VStack(alignment: .leading, spacing: 3) {
                Group {
                    if store.streak > 0 {
                        CountingText(value: store.streak, from: min(Self.counted, store.streak), delay: 0.25) { "\($0) day streak" }
                    } else {
                        Text("One tick starts your streak")
                    }
                }
                    .onDisappear { Self.counted = store.streak }
                    .font(Theme.font(26, .black))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(facts)
                    .font(Theme.font(15, .bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            MeArrow(colour: .white)
                .padding(.trailing, 22)
        }
        .frame(maxWidth: .infinity, minHeight: 116)
        .background(
            LinearGradient(colors: [Color(hex: 0x7C8FF8), Color(hex: 0x6F7EF2), Color(hex: 0x9A8CF5)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .overlay { CardShine(beat: shine) }
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(store.streak > 0 ? "\(store.streak) day streak, longest \(store.longestStreak)"
                                             : "One tick starts your streak. \(facts)")
    }

    /// No "Longest 0".
    private var facts: String {
        let rest = store.restDaysLeftThisWeek == 1 ? "1 rest day left" : "rest day used"
        return store.longestStreak > 0 ? "Longest \(store.longestStreak) · \(rest)" : rest.prefix(1).uppercased() + rest.dropFirst()
    }
}

// MARK: - Closet card

/// Goj's closet as a row of round outfit badges; the ones not owned yet are grey and faint.
struct MeClosetCard: View {
    @EnvironmentObject private var store: HabitStore
    @ObservedObject private var plus = MeiPlus.shared      // its pieces count as owned
    var beat = 0
    @State private var here = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("\(MeiName.shown)'s closet")
                .font(Theme.font(26, .black))
                .foregroundStyle(MeLook.titleBlue)
            HStack(spacing: 0) {
                HStack(spacing: -10) {
                    // Four badges: what he owns first, then the next ones to get.
                    ForEach(Array(Array((store.ownedOutfits.reversed() + OutfitID.inShop.filter { store.owns($0) && !store.ownedOutfits.contains($0) } + OutfitID.inShop.filter { !store.owns($0) }).prefix(Phone.small ? 3 : 4)).enumerated()), id: \.element) { i, outfit in
                        let owned = store.owns(outfit)
                        ZStack {
                            Circle().fill(owned ? Color.white : Color(hex: 0xEEF1FF))
                            // Not owned yet: the same icon, greyed and faint.
                            Image(outfit.icon).resizable().scaledToFit().frame(width: 32, height: 32)
                                .iconMove(.sway, i == beat % 4 ? beat : 0)
                                .saturation(owned ? 1 : 0)
                                .opacity(owned ? 1 : 0.38)
                        }
                        .frame(width: 52, height: 52)
                        .overlay(Circle().strokeBorder(Color(hex: 0xE6EAFF), lineWidth: 3))
                        .pops(here, i, step: 0.07)
                    }
                }
                .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { here = true } }
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(OutfitID.inShop.filter { store.owns($0) }.count) of \(OutfitID.inShop.count)")
                        .font(Theme.font(16, .black))
                        .foregroundStyle(Theme.ink)
                    Text("\(store.stars) \(store.stars == 1 ? "star" : "stars")")
                        .font(Theme.font(13, .heavy))
                        .foregroundStyle(Theme.muted)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.leading, 12)
                Spacer(minLength: 6)
                SVGShape(d: "M5 12h14M13 6l6 6-6 6", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                    .stroke(Theme.ink, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                    .frame(width: 20, height: 20)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(.white))
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [Color(hex: 0xCFE0FF), Color(hex: 0xD9D6FF), Color(hex: 0xF0D9F5)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(MeiName.shown)'s closet, \(OutfitID.inShop.filter { store.owns($0) }.count) of \(OutfitID.inShop.count) outfits, \(store.stars) stars")
    }
}

// MARK: - Tiles

/// One of the three small tiles: a glossy icon, a label and a real value. `dot` marks something to do.
struct MeTile: View {
    var icon: String
    var title: String
    var value: String
    var dot = false
    /// Today's mood shows as Mei's face in place of the icon.
    var face: Mood? = nil
    var move = IconMove.Kind.turn
    var beat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Spacer(minLength: 0)
                Group {
                    if let face { MoodFace(mood: face, size: 38) } else { GlossyIcon(name: icon, size: 38) }
                }
                .iconMove(move, beat)
            }
            Spacer(minLength: 4)
            Text(title)
                .font(Theme.font(15, .heavy))
                .foregroundStyle(MeLook.titleBlue)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            HStack(spacing: 3) {
                Text(value)
                    .font(Theme.font(15, .heavy))
                    .foregroundStyle(MeLook.titleBlue)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                SVGShape(d: "M9 5l7 7-7 7", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                    .stroke(MeLook.titleBlue, style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
                    .frame(width: 11, height: 11)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [MeLook.tileTop, MeLook.tileBottom], startPoint: .topLeading, endPoint: .bottomTrailing))
        )
        .overlay(alignment: .topLeading) {
            if dot {
                Circle().fill(Theme.badge)
                    .frame(width: 14, height: 14)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2.5))
                    .iconMove(.heart, beat)
                    .offset(x: 10, y: 10)
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(value)")
    }
}

// MARK: - Grouped rows

/// A row in a grouped list: glossy icon, bold label, and a value, a control or a chevron at the end.
struct MeRow<Trailing: View>: View {
    var icon: String
    var title: String
    var note: String? = nil
    @ViewBuilder var trailing: () -> Trailing
    /// A wide control goes under its title at the big text sizes, so the title never breaks inside a word.
    var wide = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if wide && typeSize > .xLarge {
            under
        } else if wide && note == nil {
            // Beside the title only when the title stays on one line ("Mei's place" broke in two).
            ViewThatFits(in: .horizontal) {
                row(trailing)
                under
            }
        } else {
            row(trailing)
        }
    }

    private var under: some View {
        VStack(alignment: .leading, spacing: note == nil ? -8 : 8) {       // a title alone leaves air under it
            row { EmptyView() }
            trailing().padding(.leading, 30 + gap)
        }
        .padding(.bottom, note == nil ? 8 : 0)
    }

    /// Tighter at the accessibility text sizes: a long word needs the room ("support" broke on a small phone).
    private var gap: CGFloat { typeSize.isAccessibilitySize ? 10 : 16 }

    private func row<End: View>(@ViewBuilder _ end: () -> End) -> some View {
        HStack(spacing: gap) {
            GlossyIcon(name: icon, size: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Theme.font(18, .heavy))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let note {
                    Text(note)
                        .font(Theme.font(13, .bold))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: typeSize.isAccessibilitySize ? 0 : 8)
            end()
        }
        .frame(minHeight: 62)
    }
}

/// The value at the end of a row, in regular weight like a setting's current choice.
struct MeValue: View {
    var text: String
    var body: some View {
        Text(text)
            .font(Theme.font(17, .semibold))
            .foregroundStyle(Theme.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

/// The person's real numbers as a grouped list.
struct MeNumbersCard: View {
    /// Opens "Your week so far" from the row about this week.
    var openWeek: () -> Void = {}
    /// Opens "My goals", the list of every goal.
    var openGoals: () -> Void = {}
    @EnvironmentObject private var store: HabitStore

    var body: some View {
        let facts = MeFacts(store: store)
        VStack(spacing: 0) {
            Button {
                Haptics.tap()
                openGoals()
            } label: {
                MeRow(icon: "glossy-note", title: "My goals") {
                    HStack(spacing: 8) {
                        MeValue(text: "\(store.habits.count)")
                        MeArrow()
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the list of every goal")
            MeRow(icon: "glossy-paw", title: "Paws earned") { MeValue(text: "\(facts.pawsEarned)") }
            MeRow(icon: "glossy-star", title: "Stars to spend") { MeValue(text: "\(store.stars)") }
            Button {
                Haptics.tap()
                openWeek()
            } label: {
                MeRow(icon: "glossy-timer", title: "Ticked this week") {
                    HStack(spacing: 8) {
                        MeValue(text: "\(facts.tickedThisWeek)")
                        MeArrow()
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens your week so far")
            MeRow(icon: "glossy-clock", title: "Best time") { MeValue(text: facts.bestTime ?? "Not yet") }
            MeRow(icon: "glossy-heart", title: "Days with \(MeiName.shown)") { MeValue(text: "\(facts.daysWithGoj)") }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
        .meSoftCard(radius: 36)
    }
}
