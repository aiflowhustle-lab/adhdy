import SwiftUI

// MARK: - Mei's jar (brain dump, 2026-12-15)

/// "Something on your mind?" A thought, a task or a worry goes into the star jar on Mei's shelf
/// in one tap, so it stops buzzing and the person can get back to what they were doing. Later a
/// note can become a habit or be let go. Opened by the jar chip beside Home's "Today" and by a tap
/// on the jar in the room. Uses `HabitStore.brainDump` (saved since the first version).
struct MeiJarView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var text = ""
    @FocusState private var typing: Bool
    @State private var line = "Something on your mind? Drop it in. Back to it later."
    @State private var happy = false
    @State private var jarBump = false
    @State private var habitFrom: ListItem?

    private var notes: [ListItem] { store.brainDump.reversed() }
    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    topRow
                    mei
                    dropCard
                    jarList
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .fullScreenCover(item: $habitFrom) { note in
            AddHabitView(prefill: note.text) { store.letGo(note) }
                .environmentObject(store)
        }
    }

    // MARK: Pieces

    private var topRow: some View {
        HStack {
            Button {
                Haptics.tap()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white.opacity(0.22)))
            }
            .accessibilityLabel("Close")
            Spacer()
            Text("Mei's jar")
                .font(Theme.font(22, .black))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            ZStack(alignment: .topTrailing) {
                Image("icon-jar").resizable().scaledToFit().frame(width: 34, height: 34)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.white))
                    .scaleEffect(jarBump ? 1.22 : 1)
                if !store.brainDump.isEmpty {
                    Text("\(store.brainDump.count)")
                        .font(Theme.font(11, .black, scales: false))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .frame(minWidth: 18, minHeight: 18)
                        .background(Capsule().fill(Theme.action))
                        .offset(x: 4, y: -4)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(store.brainDump.count) notes in the jar")
        }
        .padding(.top, 8)
    }

    private var mei: some View {
        VStack(spacing: 6) {
            GojHomeRig(eyes: happy ? .happy : .open, happy: happy, autoBlink: !happy)
                .frame(width: 140, height: 148)
                .compositingGroup()
                .shadow(color: Color.black.opacity(0.08), radius: 8, y: 6)
                .accessibilityHidden(true)
            Text(line)
                .font(Theme.font(16, .heavy))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .id(line)
                .transition(.opacity)
        }
    }

    private var dropCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("A thought, a task, a worry...", text: $text, axis: .vertical)
                .font(Theme.font(18, .bold))
                .foregroundStyle(Theme.ink)
                .lineLimit(1...4)
                .focused($typing)
                .submitLabel(.done)
                .onSubmit(drop)
            HStack {
                Text("Stays on this phone.")
                    .font(Theme.font(12, .semibold))
                    .foregroundStyle(Theme.muted)
                Spacer()
                Button(action: drop) {
                    Text("Drop it in")
                        .font(Theme.font(15, .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 40)
                        .background(Capsule().fill(Theme.action))
                }
                .buttonStyle(PressScale())
                .disabled(trimmed.isEmpty)
                .opacity(trimmed.isEmpty ? 0.45 : 1)
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Color.white))
    }

    @ViewBuilder
    private var jarList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(notes.isEmpty ? "The jar is empty" : "In the jar")
                .font(Theme.font(18, .black))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            if notes.isEmpty {
                Text("Your head's clear for now. Nice.")
                    .font(Theme.font(15, .bold))
                    .foregroundStyle(.white.opacity(0.85))
            }
            ForEach(notes) { note in
                NoteRow(note: note,
                        onHabit: { Haptics.tap(); habitFrom = note },
                        onLetGo: { letGo(note) })
                    .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity),
                                            removal: .scale(scale: 0.6).combined(with: .opacity)))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
    }

    // MARK: Actions

    private func drop() {
        guard !trimmed.isEmpty else { return }
        let words = trimmed
        Haptics.success()
        WheelSounds.shared.pet()
        withAnimation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.7)) {
            store.dropInJar(words)
            text = ""
            happy = true
            jarBump = true
            line = ["Safe in the jar. Back to what you were doing.", "Got it. Your head can let go now.",
                    "In it goes. No need to hold it."][store.brainDump.count % 3]
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { jarBump = false }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation(.easeInOut(duration: 0.3)) { happy = false }
        }
    }

    private func letGo(_ note: ListItem) {
        Haptics.tap()
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
            store.letGo(note)
            line = "Let go. That's allowed."
        }
    }
}

/// One note in the jar: the words, then "Make it a habit" and "Let it go".
private struct NoteRow: View {
    let note: ListItem
    var onHabit: () -> Void
    var onLetGo: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(note.text)
                .font(Theme.font(17, .bold))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button { onHabit() } label: {
                    Label("Make it a habit", systemImage: "plus")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.action)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 36)
                        .background(Capsule().fill(Theme.periWash))
                }
                .buttonStyle(PressScale())
                Button { onLetGo() } label: {
                    Text("Let it go")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.muted)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 36)
                        .background(Capsule().fill(Theme.secondaryFill))
                }
                .buttonStyle(PressScale())
                Spacer(minLength: 0)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white))
        .accessibilityElement(children: .contain)
    }
}

extension HabitStore {
    /// Puts a note in Mei's jar.
    func dropInJar(_ text: String) {
        brainDump.append(ListItem(text: text))
    }

    /// Takes a note out of the jar (let go, or turned into a habit).
    func letGo(_ note: ListItem) {
        brainDump.removeAll { $0.id == note.id }
    }
}

extension Notification.Name {
    /// The jar on the room's shelf was tapped: Home opens Mei's jar.
    static let openMeiJar = Notification.Name("goj.openMeiJar")
}
