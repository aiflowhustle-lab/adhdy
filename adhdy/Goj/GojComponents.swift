import Combine
import SwiftUI

// Shared pieces for the Focus, Brain tools, Quests and Progress screens.
// (Named GojComponents.swift because the onboarding already has a Components.swift,
// and Xcode won't build two files with the same name in one target.)

// MARK: - Navigation between tabs

/// Lets one tab open another, e.g. Home's "Can't pick?" opening Quests.
/// The smallest iPhones this app runs on (SE, 667 pt tall; every other one is 812 or more).
/// Screens made for a tall phone give Mei and the air around Mei less room there (2026-12-16).
enum Phone {
    /// How far down the clock and battery reach.
    @MainActor static var top: CGFloat {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.keyWindow?.safeAreaInsets.top ?? 47
    }

    static let small = UIScreen.main.bounds.height < 700
}

final class GojNav: ObservableObject {
    @Published var tab: AppTab = .home
    @Published var previousTab: AppTab = .home

    func go(_ new: AppTab) {
        guard new != tab else { return }
        previousTab = tab
        tab = new
    }

    /// Today's tiny things live on Home.
    func openTasks() {
        go(.home)
    }
}

// MARK: - Press feedback

/// A button that dips a little while pressed (it lived in BreatheView.swift until 2026-12-15).
struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Scene header

/// A full-width drawn scene that keeps its proportions and sits under the status bar.
struct SceneImage: View {
    var name: String
    var aspect: CGFloat          // height / width of the art
    var width: CGFloat

    var body: some View {
        Image(name)
            .resizable()
            .frame(width: width, height: width * aspect)
            .accessibilityHidden(true)
    }
}

// MARK: - Buttons

struct PrimaryPill: ButtonStyle {
    var enabled = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(18, .heavy))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.horizontal, 12)
            .background(Capsule().fill(enabled ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Theme.skySoft)))
            .shadow(color: Theme.accentBottom.opacity(enabled ? 0.3 : 0), radius: 12, x: 0, y: 8)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// Secondary capsule: pale grey-blue fill, navy text, no border.
typealias SecondaryPill = OutlinePill

struct OutlinePill: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(18, .heavy))
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 12)
            .background(Capsule().fill(Theme.secondaryFill))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// Round white "x" close button for sheets.
struct CloseButton: View {
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(Theme.ink)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color(hex: 0xEEF8FD)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close")
    }
}

// MARK: - Chips

/// A white rounded chip, used for parked thoughts.
struct TextChip: View {
    var text: String
    var onRemove: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 6) {
            Text(text)
                .font(Theme.font(16, .heavy))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if let onRemove {
                Button(action: onRemove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(Theme.muted)
                        .frame(width: 40, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove \(text)")
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, onRemove == nil ? 14 : 0)
        .frame(minHeight: 44)
        .background(Capsule().fill(Color.white))
    }
}

/// A selectable pill, e.g. focus durations.
struct ChoicePill: View {
    var label: String
    var selected: Bool
    var compact = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(Theme.font(compact ? 15 : 16, .heavy))
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(selected ? .white : Theme.ink)
                .padding(.horizontal, compact ? 8 : 14)
                .frame(minWidth: compact ? 62 : 56, minHeight: 44)
                .background(Capsule().fill(selected ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Theme.secondaryFill)))
                .shadow(color: selected ? Theme.accentBottom.opacity(0.28) : .clear, radius: 8, x: 0, y: 5)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - Progress

/// The blue gradient bar from the mockups.
struct GojProgressBar: View {
    var fraction: CGFloat
    var height: CGFloat = 12

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.secondaryFill)
                if fraction > 0 {
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.skyLight, Theme.accentBottom], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(height, geo.size.width * min(1, fraction)))
                }
            }
        }
        .frame(height: height)
        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: fraction)
    }
}

/// Circular timer ring.
struct TimerRing: View {
    var fraction: CGFloat          // 0...1 of the time left
    var lineWidth: CGFloat = 16

    var body: some View {
        ZStack {
            Circle().stroke(Theme.track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, fraction))
                .stroke(Theme.sky, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.3), value: fraction)
        }
    }
}

// MARK: - Text

/// Small uppercase label, e.g. "WORKING ON".
struct Eyebrow: View {
    var text: String
    var color: Color = Theme.muted
    var body: some View {
        Text(text.uppercased())
            .font(Theme.font(12, .heavy))
            .tracking(1.2)
            .foregroundStyle(color)
    }
}

/// A section title with an optional trailing note or button.
struct ScreenSectionTitle<Trailing: View>: View {
    var title: String
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(Theme.font(22, .heavy))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            trailing()
        }
    }
}

extension ScreenSectionTitle where Trailing == EmptyView {
    init(title: String) {
        self.title = title
        self.trailing = { EmptyView() }
    }
}

// MARK: - Editable list (brain dump, fun menu, wind-down)

/// A list of lines you can add to, tick and delete.
struct EditableList: View {
    @Binding var items: [ListItem]
    var placeholder: String
    var tickable: Bool
    var onToggle: (ListItem) -> Void = { _ in }

    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                TextField(placeholder, text: $draft)
                    .font(Theme.font(16, .semibold))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(focused ? Theme.sky : Theme.chipLine, lineWidth: 2.5)
                    )
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit(add)
                Button(action: add) {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(Circle().fill(draft.trimmingCharacters(in: .whitespaces).isEmpty ? Theme.skySoft : Theme.sky))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add")
            }

            ForEach(items) { item in
                HStack(spacing: 12) {
                    if tickable {
                        Button {
                            Haptics.tap()
                            onToggle(item)
                        } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(item.isDoneToday ? Theme.sky : Color(hex: 0xF4FAFE))
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(item.isDoneToday ? Theme.sky : Theme.chipLine, lineWidth: 2)
                                if item.isDoneToday {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 15, weight: .heavy))
                                        .foregroundStyle(.white)
                                }
                            }
                            .frame(width: 36, height: 36)
                            .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(item.isDoneToday ? "Undo \(item.text)" : "Mark \(item.text) done")
                    }
                    Text(item.text)
                        .font(Theme.font(16, .bold))
                        .strikethrough(tickable && item.isDoneToday, color: Theme.doneText)
                        .foregroundStyle(tickable && item.isDoneToday ? Theme.doneText : Theme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button {
                        withAnimation { items.removeAll { $0.id == item.id } }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(Theme.muted)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Delete \(item.text)")
                }
                .padding(.leading, tickable ? 6 : 16)
                .padding(.vertical, 4)
                .card(radius: 18)
            }
        }
    }

    private func add() {
        let t = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        Haptics.tap()
        withAnimation { items.append(ListItem(text: t)) }
        draft = ""
    }
}

/// The layout shared by the Brain tools sheets: Goj and a bubble on top, white sheet below.
struct ToolSheet<Content: View>: View {
    var title: String
    var pose: String
    var line: String
    var tint: Color
    @ViewBuilder var content: () -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 12) {
                CoatImage(pose)
                    .scaledToFit()
                    .frame(width: 96)
                    .offset(y: 12)
                    .accessibilityHidden(true)
                SpeechBubble(name: "\(MeiName.shown)", text: line)
                    .padding(.bottom, 44)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 26)
            .padding(.top, 28)
            .zIndex(1)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text(title)
                            .font(Theme.font(22, .heavy))
                            .foregroundStyle(Theme.ink)
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        CloseButton { dismiss() }
                    }
                    content()
                }
                .padding(.horizontal, 20)
                .padding(.top, 22)
                .padding(.bottom, 40)
            }
            .background(
                TopRoundedShape(radius: 32)
                    .fill(Color.white)
                    .shadow(color: Theme.shadow, radius: 14, x: 0, y: -6)
                    .ignoresSafeArea(edges: .bottom)
            )
        }
        .background(LinearGradient(colors: [tint, Theme.skyTop], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Screen header (big title, Goj peeking over the first card)

/// Big chunky screen title. Goj stands on the right and the card under the header hides his feet,
/// so he looks like he's peeking over it. Put the card straight after this in a VStack with spacing 0.
struct ScreenHeader<Trailing: View>: View {
    var title: String
    var subtitle: String? = nil
    var pose: String? = nil
    var poseWidth: CGFloat = 116
    /// How much of Goj the next card covers.
    var poseHidden: CGFloat = 44
    /// Space kept free on the right for the trailing control.
    var trailingWidth: CGFloat = 0
    @ViewBuilder var trailing: () -> Trailing
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(alignment: .bottom, spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Theme.font(Theme.titleSize, .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .font(Theme.font(16, .bold))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.bottom, 18)
            .frame(maxWidth: .infinity, alignment: .leading)

            if let pose, !typeSize.isAccessibilitySize {
                CoatImage(pose)
                    .scaledToFit()
                    .frame(width: poseWidth)
                    .padding(.bottom, -poseHidden)
                    .padding(.trailing, trailingWidth > 0 ? trailingWidth - 18 : 0)
                    .accessibilityHidden(true)
            }
        }
        .overlay(alignment: .topTrailing) { trailing() }
        .padding(.horizontal, 20)
    }
}

extension ScreenHeader where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil, pose: String? = nil, poseWidth: CGFloat = 116, poseHidden: CGFloat = 44) {
        self.init(title: title, subtitle: subtitle, pose: pose, poseWidth: poseWidth, poseHidden: poseHidden, trailingWidth: 0) { EmptyView() }
    }
}

/// Big section heading between card groups, like "How does your brain feel?".
struct SectionHeading<Trailing: View>: View {
    var title: String
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(Theme.font(26, .heavy))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.horizontal, 22)
        .padding(.top, 30)
        .padding(.bottom, 14)
    }
}

extension SectionHeading where Trailing == EmptyView {
    init(title: String) {
        self.title = title
        self.trailing = { EmptyView() }
    }
}

/// Small grey heading above a grouped list card ("General").
struct GroupHeading: View {
    var title: String
    var body: some View {
        Text(title)
            .font(Theme.font(18, .heavy))
            .foregroundStyle(Theme.muted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 26)
            .padding(.top, 26)
            .padding(.bottom, 10)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The label at the top of a dashboard card: a drawn icon and a name.
struct CardLabel: View {
    var icon: String
    var title: String
    var body: some View {
        HStack(spacing: 8) {
            Image(icon).resizable().scaledToFit().frame(width: 26, height: 26)
                .accessibilityHidden(true)
            Text(title)
                .font(Theme.font(17, .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Goj in a soft pale circle, tucked into the corner of a card.
struct CornerGoj: View {
    var pose: String
    var size: CGFloat = 92
    var body: some View {
        ZStack {
            Circle().fill(Theme.skyWash.opacity(0.8)).frame(width: size, height: size)
            CoatImage(pose).scaledToFit().frame(width: size * 0.86)
                .offset(y: size * 0.12)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

/// A white card holding rows, like the settings lists.
struct GroupedCard<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        VStack(spacing: 0) { content() }
            .padding(.vertical, 8)
            .card(radius: 30)
            .padding(.horizontal, 20)
    }
}

/// One row in a grouped card: drawn icon, bold title, optional value, chevron.
struct GroupedRow: View {
    var icon: String
    var title: String
    var value: String? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(icon).resizable().scaledToFit().frame(width: 30, height: 30)
                    .accessibilityHidden(true)
                Text(title)
                    .font(Theme.font(18, .heavy))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let value {
                    Text(value)
                        .font(Theme.font(16, .semibold))
                        .foregroundStyle(Theme.muted)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(Theme.doneText)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 22)
            .frame(minHeight: 62)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Small round "+" in the corner of a card.
struct MiniPlusButton: View {
    var label: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 17, weight: .heavy))
                .foregroundStyle(Theme.muted)
                .frame(width: 38, height: 38)
                .background(Circle().fill(Theme.skyWash))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - Speech bubble and icon tile

struct SpeechBubble: View {
    var name: String
    var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(name).font(Theme.font(11, .heavy)).foregroundStyle(Theme.link)
            Text(text)
                .font(Theme.font(13, .bold))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .id(text)
                .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .bottomLeading)))
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
        .background(
            BubbleShape()
                .fill(Color.white)
                .shadow(color: Theme.shadow, radius: 10, x: 0, y: 5)
        )
    }
}

/// Rounded rectangle with a small bottom-left corner, pointing at Goj.
struct BubbleShape: Shape {
    func path(in r: CGRect) -> Path {
        let big: CGFloat = 18, small: CGFloat = 4
        var p = Path()
        p.move(to: CGPoint(x: r.minX + big, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - big, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + big), control: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - big))
        p.addQuadCurve(to: CGPoint(x: r.maxX - big, y: r.maxY), control: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + small, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - small), control: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + big))
        p.addQuadCurve(to: CGPoint(x: r.minX + big, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
        p.closeSubpath()
        return p
    }
}


struct IconTile: View {
    var icon: String
    var tile: Color
    var size: CGFloat

    var body: some View {
        Image(icon)
            .resizable()
            .scaledToFit()
            .frame(width: size * 0.66, height: size * 0.66)
            .frame(width: size, height: size)
            .background(RoundedRectangle(cornerRadius: size * 0.34, style: .continuous).fill(tile))
            .accessibilityHidden(true)
    }
}
