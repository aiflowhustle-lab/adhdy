import SwiftUI

struct AddHabitView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var icon = "icon-water"
    @State private var time: TimeOfDay = .morning
    @State private var repeatRule: RepeatRule = .daily
    @State private var split = false
    @State private var steps: [String] = ["", ""]
    @State private var duration = ""
    @FocusState private var titleFocused: Bool

    /// Brain tools' "Task feels huge" opens this with Split it up already on.
    init(startSplit: Bool = false) {
        _split = State(initialValue: startSplit)
    }

    private struct IconChoice: Identifiable {
        let icon: String
        let tile: UInt32
        var id: String { icon }
    }

    private let iconChoices: [IconChoice] = [
        IconChoice(icon: "icon-water", tile: 0xDDF2FD), IconChoice(icon: "icon-curtains", tile: 0xFFF2D2),
        IconChoice(icon: "icon-stretch", tile: 0xEEE8FC), IconChoice(icon: "icon-pills", tile: 0xE0F7EE),
        IconChoice(icon: "icon-sneaker", tile: 0xFFE7E1), IconChoice(icon: "icon-phone", tile: 0xE3E6FB),
        IconChoice(icon: "icon-notebook", tile: 0xEEE8FC), IconChoice(icon: "icon-heart", tile: 0xFFE6EE),
    ]

    private struct Idea: Identifiable {
        let id = UUID()
        let title: String, duration: String, icon: String, tile: UInt32
    }

    private let ideas = [
        Idea(title: "Brain dump for 2 min", duration: "2 min", icon: "icon-notebook", tile: 0xEFE8FB),
        Idea(title: "Reply to one text", duration: "1 min", icon: "icon-phone", tile: 0xE3E6FB),
        Idea(title: "Put one thing back", duration: "30 sec", icon: "icon-boxes", tile: 0xFFF2D2),
        Idea(title: "Walk to the mailbox", duration: "5 min", icon: "icon-sneaker", tile: 0xFFE7E1),
    ]

    private var trimmed: String { title.trimmingCharacters(in: .whitespaces) }
    private var tileFor: UInt32 { iconChoices.first(where: { $0.icon == icon })?.tile ?? 0xDDF2FD }

    var body: some View {
        VStack(spacing: 0) {
            // Goj thinking + speech bubble
            HStack(alignment: .bottom, spacing: 12) {
                Image("GojThink")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96)
                    .offset(y: 12)
                SpeechBubble(name: "Goj", text: "Keep it tiny. What's one small thing?")
                    .padding(.bottom, 44)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 26)
            .padding(.top, 28)
            .zIndex(1)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("New habit").font(Theme.font(22, .heavy))
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .heavy))
                                .foregroundStyle(Theme.ink)
                                .frame(width: 44, height: 44)
                                .background(Circle().fill(Color(hex: 0xEEF8FD)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Close")
                    }
                    .padding(.bottom, 14)

                    TextField("Put my keys in the bowl", text: $title)
                        .font(Theme.font(16, .semibold))
                        .padding(.horizontal, 14)
                        .frame(height: 56)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(titleFocused ? Theme.sky : Theme.chipLine, lineWidth: 2.5)
                        )
                        .focused($titleFocused)
                        .submitLabel(.done)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(iconChoices) { choice in
                                Button {
                                    Haptics.tap()
                                    icon = choice.icon
                                } label: {
                                    IconTile(icon: choice.icon, tile: Color(hex: choice.tile), size: 46)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 17, style: .continuous)
                                                .strokeBorder(icon == choice.icon ? Theme.sky : .clear, lineWidth: 3)
                                                .padding(-4)
                                        )
                                        .padding(4)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(choice.icon.replacingOccurrences(of: "icon-", with: "") + " icon")
                            }
                        }
                    }
                    .padding(.vertical, 10)

                    label("When")
                    FlowLayout(spacing: 8) {
                        ForEach([TimeOfDay.morning, .afternoon, .evening, .anytime]) { t in
                            Button {
                                Haptics.tap()
                                time = t
                            } label: {
                                HStack(spacing: 6) {
                                    Image(t.icon).resizable().frame(width: 22, height: 22)
                                    Text(t.rawValue).font(Theme.font(14, .bold))
                                }
                                .foregroundStyle(time == t ? .white : Theme.ink)
                                .padding(.leading, 6)
                                .padding(.trailing, 12)
                                .frame(height: 40)
                                .background(Capsule().fill(time == t ? Theme.sky : Color.white))
                                .overlay(Capsule().stroke(time == t ? Theme.sky : Theme.chipLine, lineWidth: 2))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.bottom, 14)

                    label("How often")
                    HStack(spacing: 0) {
                        ForEach(RepeatRule.allCases) { r in
                            Button {
                                Haptics.tap()
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { repeatRule = r }
                            } label: {
                                Text(r.rawValue)
                                    .font(Theme.font(14, .bold))
                                    .foregroundStyle(repeatRule == r ? Theme.ink : Theme.muted)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(repeatRule == r ? Color.white : .clear)
                                            .shadow(color: repeatRule == r ? Theme.shadow : .clear, radius: 4, x: 0, y: 2)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(hex: 0xEEF8FD)))
                    .padding(.bottom, 14)

                    splitBox.padding(.bottom, 16)

                    label("Ideas from Goj")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(ideas) { idea in
                                Button {
                                    Haptics.tap()
                                    title = idea.title
                                    icon = idea.icon
                                    duration = idea.duration
                                } label: {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Image(idea.icon).resizable().frame(width: 34, height: 34)
                                        Text(idea.title)
                                            .font(Theme.font(13, .bold))
                                            .foregroundStyle(Theme.ink)
                                            .multilineTextAlignment(.leading)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer(minLength: 0)
                                    }
                                    .padding(12)
                                    .frame(width: 128, height: 104, alignment: .topLeading)
                                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(hex: idea.tile)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.bottom, 100)
                }
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 20)
                .padding(.top, 22)
            }
            .background(
                TopRoundedShape(radius: 32)
                    .fill(Color.white)
                    .shadow(color: Theme.shadow, radius: 14, x: 0, y: -6)
                    .ignoresSafeArea(edges: .bottom)
            )
        }
        .background(
            LinearGradient(colors: [Color(hex: 0xB5ECFF), Theme.skyTop], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
        .overlay(alignment: .bottom) { addButton }
        .presentationDragIndicator(.visible)
    }

    private var addButton: some View {
        Button(action: save) {
            HStack(spacing: 8) {
                Text("Add habit")
                Image("icon-paw").resizable().frame(width: 22, height: 22)
            }
            .font(Theme.font(17, .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(Capsule().fill(trimmed.isEmpty ? Theme.skySoft : Theme.sky))
            .shadow(color: Theme.sky.opacity(trimmed.isEmpty ? 0 : 0.4), radius: 10, x: 0, y: 6)
        }
        .buttonStyle(.plain)
        .disabled(trimmed.isEmpty)
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 8)
        .background(
            LinearGradient(colors: [.white.opacity(0), .white], startPoint: .top, endPoint: .center)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var splitBox: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: $split.animation(.easeInOut)) {
                HStack(spacing: 12) {
                    Image("icon-boxes").resizable().frame(width: 34, height: 34)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Too big? Split it up").font(Theme.font(14, .bold))
                        Text("Break it into tiny steps").font(Theme.font(12, .semibold)).foregroundStyle(Theme.muted)
                    }
                }
            }
            .tint(Theme.sky)

            if split {
                ForEach(steps.indices, id: \.self) { i in
                    HStack(spacing: 8) {
                        Text("\(i + 1)")
                            .font(Theme.font(13, .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(Theme.sky))
                        TextField(i == 0 ? "First tiny step" : "Next step", text: $steps[i])
                            .font(Theme.font(14, .semibold))
                            .padding(.horizontal, 12)
                            .frame(height: 42)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                    }
                }
                if steps.count < 5 {
                    Button {
                        steps.append("")
                    } label: {
                        Label("Add a step", systemImage: "plus")
                            .font(Theme.font(13, .bold))
                            .foregroundStyle(Theme.link)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(hex: 0xFFF6DC)))
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(Theme.font(13, .bold))
            .foregroundStyle(Theme.muted)
            .padding(.bottom, 8)
    }

    private func save() {
        guard !trimmed.isEmpty else { return }
        var habit = Habit(title: trimmed, duration: duration, icon: icon, tileHex: tileFor, time: time, repeatRule: repeatRule)
        if let idea = ideas.first(where: { $0.title == trimmed }) {
            habit.tileHex = idea.tile
        }
        if split {
            habit.steps = steps.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        }
        store.add(habit)
        Haptics.success()
        dismiss()
    }
}

/// Rectangle with only the top corners rounded (iOS 16 friendly).
struct TopRoundedShape: Shape {
    var radius: CGFloat
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + radius))
        p.addQuadCurve(to: CGPoint(x: r.minX + radius, y: r.minY), control: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - radius, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY + radius), control: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// Wraps chips onto new lines (iOS 16+).
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

#Preview {
    AddHabitView().environmentObject(HabitStore())
}
