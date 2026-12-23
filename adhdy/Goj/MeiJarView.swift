import SwiftUI

// MARK: - Mei's jar (brain dump, 2026-12-15)

/// "Something on your mind?" A thought, a task or a worry goes into the star jar on Mei's shelf
/// in one tap, so it stops buzzing and the person can get back to what they were doing. Later a
/// note can become a habit or be let go. Opened by the jar chip beside Home's "Today" and by a tap
/// on the jar in the room. Uses `HabitStore.brainDump` (saved since the first version).
struct MeiJarView: View {
    @EnvironmentObject private var store: HabitStore
    @ObservedObject private var plus = MeiPlus.shared      // redraws the "Plus" tag when it changes
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var text = ""
    @FocusState private var typing: Bool
    @State private var line = "Something on your mind? Drop it in."
    @State private var cue: WelcomeMei.Cue = .hello
    @State private var beat = 0
    // The jar and the papers on their way (JarScene.swift, 2026-12-22)
    @State private var places = FrameBox()
    @State private var flights: [NoteFlight] = []
    @State private var inAir: Set<UUID> = []       // saved, but not in the jar on screen yet
    @State private var notListed: Set<UUID> = []   // the same for the list below
    @State private var lidOpen = false
    @State private var lidID = 0
    @State private var rock = 0
    @State private var land = 0
    @State private var here = false
    #if DEBUG
    @State private var filmed = 0
    #endif
    @State private var habitFrom: ListItem?
    @State private var showPlus = false
    @State private var waiting: ListItem?       // the note that asked for Mei Plus

    private var notes: [ListItem] { store.brainDump.reversed().filter { !notListed.contains($0.id) } }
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
            ForEach(flights) { NoteFlightView(flight: $0) }
        }
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { here = true } }
        .onChange(of: text) { old, now in if now.count > old.count { tell(.letter) } }
        #if DEBUG
        .onAppear { if FilmCue.name == "jar" { FilmCue.wait { NotificationCenter.default.post(name: .init("goj.film"), object: nil) } } }
        .onReceive(NotificationCenter.default.publisher(for: .init("goj.film"))) { _ in film() }
        #endif
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .fullScreenCover(item: $habitFrom) { note in
            AddHabitView(prefill: note.text) { store.letGo(note) }
                .environmentObject(store)
        }
        .fullScreenCover(isPresented: $showPlus, onDismiss: {
            if !store.goalsFull { habitFrom = waiting }
            waiting = nil
        }) { PaywallView().environmentObject(store) }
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
                    .foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.pill))
            }
            .accessibilityLabel("Close")
            Spacer()
            Text("\(MeiName.shown)'s jar")
                .font(Theme.font(22, .black))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Color.clear.frame(width: 44, height: 44)        // keeps the title in the middle
        }
        .padding(.top, 8)
    }

    private var mei: some View {
        VStack(spacing: 6) {
            HStack(alignment: .bottom, spacing: 2) {
                WelcomeMei(width: 140, cue: cue, beat: beat, wear: store.worn.clothes)
                jar
            }
            Text(line)
                .font(Theme.font(16, .heavy))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .id(line)
                .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: reduceMotion ? 0 : 8)).animation(.easeOut(duration: 0.25).delay(0.13)),
                                        removal: .opacity.animation(.easeIn(duration: 0.1))))
        }
    }

    private var jarWidth: CGFloat { 118 }
    private var jar: some View {
        JarView(notes: store.brainDump.map(\.id).filter { !inAir.contains($0) },
                open: lidOpen, rock: rock, land: land, here: here, width: jarWidth)
            .remembers("jar", in: places)
            .overlay(alignment: .topTrailing) {
                let n = store.brainDump.count - inAir.count
                if n > 0 {
                    Text("\(n)")
                        .font(Theme.font(13, .black, scales: false))
                        .contentTransition(.numericText())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .frame(minWidth: 26, minHeight: 26)
                        .background(Capsule().fill(Theme.action))
                        .overlay(Capsule().stroke(.white, lineWidth: 2))
                        .offset(x: -4, y: 14)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                Haptics.tap()
                rock += 1
                land += 1
                tell(.jar)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(store.brainDump.count == 1 ? "1 note in the jar" : "\(store.brainDump.count) notes in the jar")
    }

    private func tell(_ cue: WelcomeMei.Cue) {
        self.cue = cue
        beat += 1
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
                .remembers("field", in: places)
            HStack {
                Text("Only you can see this.")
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
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            if notes.isEmpty {
                Text("Your head's clear for now. Nice.")
                    .font(Theme.font(15, .bold))
                    .foregroundStyle(Theme.ink)
            }
            ForEach(notes) { note in
                NoteRow(note: note,
                        full: store.goalsFull,
                        onHabit: {
                            Haptics.tap()
                            if store.goalsFull { waiting = note; showPlus = true } else { habitFrom = note }
                        },
                        onLetGo: { letGo(note) })
                    .remembers(note.id.uuidString, in: places)
                    .transition(.asymmetric(insertion: reduceMotion ? .opacity : .offset(y: -24).combined(with: .scale(scale: 0.94)).combined(with: .opacity),
                                            removal: reduceMotion ? .opacity : .identity))      // the paper takes over from the row
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
    }

    // MARK: Actions

    /// The words fold up, fly over and fall in. The note is saved at once, whatever happens on screen.
    private func drop() {
        guard !trimmed.isEmpty else { return }
        let words = trimmed
        let safe = ["Safe in the jar. Back to what you were doing.", "Got it. Your head can let go now.",
                    "In it goes. No need to hold it."][(store.brainDump.count + 1) % 3]
        guard !reduceMotion, let field = places["field"], let jar = places["jar"], jar.maxY > 60 else {
            Haptics.success()
            withAnimation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.7)) {
                store.dropInJar(words)
                text = ""
                line = safe
            }
            tell(.glad)
            return
        }
        Haptics.tap()
        let n = store.brainDump.count, unit = jarWidth / 96
        store.dropInJar(words)
        guard let id = store.brainDump.last?.id else { return }
        inAir.insert(id)
        notListed.insert(id)
        text = ""
        tell(.toss)
        let flight = NoteFlight(text: words, from: field.insetBy(dx: -10, dy: -10),
                                way: .jar(CGPoint(x: jar.minX + 48 * unit, y: jar.minY + 14 * unit), unit: unit, turn: JarView.turn(n)))
        flights.append(flight)
        lidID += 1
        let lid = lidID
        after(0.5) { withAnimation(.spring(response: 0.26, dampingFraction: 0.55)) { lidOpen = true } }
        after(NoteFlight.mouth) {
            withAnimation(.timingCurve(0.5, 0, 0.9, 0.6, duration: 0.17)) { _ = inAir.remove(id) }
        }
        after(NoteFlight.mouth + 0.17) {
            Haptics.typeTick()
            land += 1
            withAnimation(.spring(response: 0.42, dampingFraction: 0.74)) {
                _ = notListed.remove(id)
                line = safe
            }
        }
        after(NoteFlight.mouth + 0.42) {
            flights.removeAll { $0.id == flight.id }
            guard lid == lidID else { return }          // another one is on its way
            Haptics.tap()
            withAnimation(.spring(response: 0.22, dampingFraction: 0.6)) { lidOpen = false }
        }
    }

    private func letGo(_ note: ListItem) {
        Haptics.tap()
        if !reduceMotion, let row = places[note.id.uuidString] {
            let flight = NoteFlight(text: note.text, from: row, way: .away)
            flights.append(flight)
            after(0.4) { Haptics.slice() }
            after(NoteFlight.gone + 0.1) { flights.removeAll { $0.id == flight.id } }
        }
        tell(.bye)
        withAnimation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.82)) {
            store.letGo(note)
            line = "Let go. That's allowed."
        }
    }

    private func after(_ seconds: Double, _ run: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: run)
    }

    #if DEBUG
    /// `-debug.play jar`: each cue drops a note in, then lets one go, then taps the jar.
    private func film() {
        filmed += 1
        switch filmed {
        case 1...3:
            text = ["Call the dentist", "Did I lock the door?", "Birthday present for Lea"][filmed - 1]
            after(0.7) { drop() }
        case 4: if let n = notes.dropFirst().first { letGo(n) }
        default: rock += 1; land += 1; tell(.jar)
        }
    }
    #endif
}

/// One note in the jar: the words, then "Make it a goal" and "Let it go".
private struct NoteRow: View {
    let note: ListItem
    var full = false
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
                    Label("Make it a goal", systemImage: "plus")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.action)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 36)
                        .background(Capsule().fill(Theme.periWash))
                }
                .buttonStyle(PressScale())
                .overlay(alignment: .topTrailing) { if full { PlusTag().scaleEffect(0.88).offset(x: 6, y: -11) } }
                .accessibilityLabel(full ? "Make it a goal. More than \(MeiPlus.freeGoals) goals come with Mei Plus" : "Make it a goal")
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
