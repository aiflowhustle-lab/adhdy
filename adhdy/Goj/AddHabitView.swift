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
    @State private var remind = false
    @State private var remindMinutes = 9 * 60
    @State private var remindBlocked = false
    @FocusState private var titleFocused: Bool

    /// The habit being changed; nil when adding a new one.
    private let editing: Habit?
    @State private var confirmDelete = false

    /// Brain tools' "Task feels huge" opens this with Split it up already on.
    init(startSplit: Bool = false) {
        editing = nil
        _split = State(initialValue: startSplit)
    }

    /// Opens the same form filled in with a habit, to change or delete it.
    init(editing habit: Habit) {
        editing = habit
        _title = State(initialValue: habit.title)
        _icon = State(initialValue: habit.icon)
        _time = State(initialValue: habit.time)
        _repeatRule = State(initialValue: habit.repeatRule)
        _duration = State(initialValue: habit.duration)
        _remind = State(initialValue: habit.remindAt != nil)
        _remindMinutes = State(initialValue: habit.remindAt ?? 9 * 60)
        _split = State(initialValue: !habit.steps.isEmpty)
        _steps = State(initialValue: habit.steps.count >= 2 ? habit.steps : habit.steps + Array(repeating: "", count: 2 - habit.steps.count))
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
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                header.padding(.bottom, 18)

                TextField("Put my keys in the bowl", text: $title)
                    .font(Theme.font(17, .bold))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 18)
                    .frame(minHeight: 58)
                    .background(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(titleFocused ? Color.white : Theme.rowFill)
                            .shadow(color: titleFocused ? Theme.accentBottom.opacity(0.14) : .clear, radius: 12, x: 0, y: 6)
                    )
                    .focused($titleFocused)
                    .submitLabel(.done)
                    .animation(.easeInOut(duration: 0.2), value: titleFocused)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(iconChoices) { choice in
                            iconButton(choice)
                        }
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 2)
                }
                .scrollClipDisabled()
                .padding(.vertical, 4)

                label("When", icon: "glossy-clock")
                FlowLayout(spacing: 8) {
                    ForEach([TimeOfDay.morning, .afternoon, .evening, .anytime]) { t in
                        ChoicePill(label: t.rawValue, selected: time == t, compact: true) {
                            Haptics.tap()
                            time = t
                        }
                    }
                }
                .padding(.bottom, 18)

                label("How often", icon: "glossy-timer")
                HStack(spacing: 0) {
                    ForEach(RepeatRule.allCases) { r in
                        Button {
                            Haptics.tap()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { repeatRule = r }
                        } label: {
                            Text(r.rawValue)
                                .font(Theme.font(14, .heavy))
                                .foregroundStyle(repeatRule == r ? Theme.ink : Theme.muted)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(repeatRule == r ? Color.white : .clear)
                                        .shadow(color: repeatRule == r ? Theme.softShadow : .clear, radius: 6, x: 0, y: 3)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(repeatRule == r ? .isSelected : [])
                    }
                }
                .padding(4)
                .background(Capsule(style: .continuous).fill(Theme.rowFill))
                .padding(.bottom, 18)

                remindBox.padding(.bottom, 12)
                splitBox.padding(.bottom, 20)

                if editing != nil {
                    Button {
                        Haptics.tap()
                        confirmDelete = true
                    } label: {
                        Text("Delete this habit")
                            .font(Theme.font(15, .heavy))
                            .foregroundStyle(Color(hex: 0xC2362B))
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Capsule(style: .continuous).fill(Color(hex: 0xFDECEA)))
                    }
                    .buttonStyle(PressScale())
                    .padding(.bottom, 110)
                    .confirmationDialog("Delete this habit?", isPresented: $confirmDelete, titleVisibility: .visible) {
                        Button("Delete", role: .destructive) {
                            if let editing { store.delete(editing) }
                            dismiss()
                        }
                        Button("Keep it", role: .cancel) {}
                    } message: {
                        Text("Your paws and streak stay.")
                    }
                }

                if editing == nil {
                label("Ideas from Goj", icon: "glossy-spark")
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
                                        .font(Theme.font(14, .heavy))
                                        .foregroundStyle(Theme.ink)
                                        .multilineTextAlignment(.leading)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                    Text(idea.duration)
                                        .font(Theme.font(12, .bold))
                                        .foregroundStyle(Theme.muted)
                                }
                                .padding(14)
                                .frame(width: 136, alignment: .topLeading)
                                .frame(minHeight: 124, alignment: .topLeading)
                                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(hex: idea.tile)))
                            }
                            .buttonStyle(PressScale())
                        }
                    }
                }
                .scrollClipDisabled()
                .padding(.bottom, 110)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
        }
        .background(Color.white.ignoresSafeArea())
        .overlay(alignment: .bottom) { addButton }
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(34)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Image("GojHead")
                .resizable()
                .scaledToFit()
                .frame(width: 40)
                .offset(y: 6)
                .frame(width: 52, height: 52)
                .background(Circle().fill(LinearGradient(colors: [Theme.tabTile, Color(hex: 0xDCEFFF)], startPoint: .top, endPoint: .bottom)))
                .clipShape(Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(editing == nil ? "New habit" : "Edit habit")
                    .font(Theme.font(26, .heavy))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Keep it tiny. What's one small thing?")
                    .font(Theme.font(14, .bold))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            CloseButton { dismiss() }
        }
    }

    private func iconButton(_ choice: IconChoice) -> some View {
        let selected = icon == choice.icon
        return Button {
            Haptics.tap()
            icon = choice.icon
        } label: {
            IconTile(icon: choice.icon, tile: Color(hex: choice.tile), size: 52)
                .shadow(color: selected ? Theme.accentBottom.opacity(0.3) : .clear, radius: 8, x: 0, y: 5)
                .scaleEffect(selected ? 1.06 : 1)
                .overlay(alignment: .topTrailing) {
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(.white)
                            .frame(width: 20, height: 20)
                            .background(Circle().fill(Theme.accent))
                            .offset(x: 5, y: -5)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: selected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(choice.icon.replacingOccurrences(of: "icon-", with: "") + " icon")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var addButton: some View {
        Button(action: save) {
            HStack(spacing: 8) {
                Text(editing == nil ? "Add habit" : "Save changes")
                Image("glossy-paw").renderingMode(.template).resizable().frame(width: 20, height: 20)
            }
        }
        .buttonStyle(PrimaryPill(enabled: !trimmed.isEmpty))
        .disabled(trimmed.isEmpty)
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .padding(.bottom, 8)
        .background(
            LinearGradient(colors: [.white.opacity(0), .white], startPoint: .top, endPoint: .center)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private var remindTime: Binding<Date> {
        Binding(
            get: { Calendar.current.date(bySettingHour: remindMinutes / 60, minute: remindMinutes % 60, second: 0, of: Date()) ?? Date() },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                remindMinutes = (parts.hour ?? 9) * 60 + (parts.minute ?? 0)
            }
        )
    }

    /// A reminder for this habit, off until asked for. Turning it on is when the system asks to allow
    /// notifications.
    private var remindBox: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: Binding(get: { remind }, set: { on in
                remindBlocked = false
                guard on else { withAnimation(.easeInOut) { remind = false }; return }
                GojReminders.askPermission { granted in
                    withAnimation(.easeInOut) { remind = granted; remindBlocked = !granted }
                }
            })) {
                HStack(spacing: 12) {
                    GlossyIcon(name: "glossy-bell", size: 30)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Remind me").font(Theme.font(15, .heavy)).foregroundStyle(Theme.ink)
                        Text("One nudge from Goj. Not if it's done.").font(Theme.font(13, .bold)).foregroundStyle(Theme.muted)
                    }
                }
            }
            .tint(Theme.accentBottom)

            if remind {
                HStack {
                    Text("At").font(Theme.font(15, .bold)).foregroundStyle(Theme.muted)
                    Spacer(minLength: 8)
                    DatePicker("Reminder time", selection: remindTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .tint(Theme.accentBottom)
                }
                .transition(.opacity)
            }
            if remindBlocked {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                } label: {
                    Text("Notifications are off for Goj. Open Settings")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.link)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
        .rowFill()
    }

    private var splitBox: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: $split.animation(.easeInOut)) {
                HStack(spacing: 12) {
                    GlossyIcon(name: "glossy-note", size: 30)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Too big? Split it up").font(Theme.font(15, .heavy)).foregroundStyle(Theme.ink)
                        Text("Break it into tiny steps").font(Theme.font(13, .bold)).foregroundStyle(Theme.muted)
                    }
                }
            }
            .tint(Theme.accentBottom)

            if split {
                ForEach(steps.indices, id: \.self) { i in
                    HStack(spacing: 8) {
                        Text("\(i + 1)")
                            .font(Theme.font(13, .heavy, scales: false))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(Theme.accent))
                            .accessibilityHidden(true)
                        TextField(i == 0 ? "First tiny step" : "Next step", text: $steps[i])
                            .font(Theme.font(15, .bold))
                            .foregroundStyle(Theme.ink)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
                            .accessibilityLabel("Step \(i + 1)")
                    }
                }
                if steps.count < 5 {
                    Button {
                        steps.append("")
                    } label: {
                        Label("Add a step", systemImage: "plus")
                            .font(Theme.font(14, .heavy))
                            .foregroundStyle(Theme.link)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .rowFill()
    }

    private func label(_ text: String, icon: String) -> some View {
        HStack(spacing: 8) {
            GlossyIcon(name: icon, size: 22)
            Text(text)
                .font(Theme.font(15, .heavy))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.bottom, 10)
    }

    private func save() {
        guard !trimmed.isEmpty else { return }
        if var changed = editing {
            changed.title = trimmed
            changed.duration = duration
            if changed.icon != icon { changed.icon = icon; changed.tileHex = tileFor }
            changed.time = time
            changed.repeatRule = repeatRule
            changed.steps = split ? steps.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } : []
            changed.remindAt = remind ? remindMinutes : nil
            store.update(changed)
            Haptics.success()
            dismiss()
            return
        }
        var habit = Habit(title: trimmed, duration: duration, icon: icon, tileHex: tileFor, time: time, repeatRule: repeatRule)
        if let idea = ideas.first(where: { $0.title == trimmed }) {
            habit.tileHex = idea.tile
        }
        if split {
            habit.steps = steps.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        }
        habit.remindAt = remind ? remindMinutes : nil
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
