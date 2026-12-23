import SwiftUI

// MARK: - Promise with a finger signature

// MARK: - Pick your first tiny tasks

// MARK: - Plan ready

/// The end of the welcome shows the plan itself (onboarding review, 2026-12-19: the quiz built
/// toward a plan that was never shown): their name, then the first habits Home will start with.
/// The end of the welcome shows the plan itself (onboarding review, 2026-12-19): their name, the
/// first habits Home will start with, and "Add my own" for up to two of their own (owner, same day).
struct PlanReadyScreen: View {
    var name: String = ""
    var plan: StarterPlan
    @Binding var own: [String]
    var onStart: () -> Void
    private var habits: [StarterPlan.Goal] { plan.goals }
    @State private var shown = false
    @State private var adding = false
    @State private var text = ""
    @FocusState private var typing: Bool

    static let ownMax = 2
    private var clean: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var title: String {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return n.isEmpty ? "Here's your plan." : "Here's your plan, \(n)."
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    if !typing {
                        // Mei watches the plan land, then cheers.
                        WelcomeMei(width: Phone.small ? 84 : habits.count > 3 ? 104 : 140, cue: own.isEmpty ? .watch : .love, beat: own.count,
                                   watching: 0.45 + Double(habits.count) * 0.22)
                            .transition(.opacity)
                    }
                    Text(title)
                        .font(GojoFont.display(30))
                        .foregroundStyle(GojoColor.ink)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7)
                        .lineLimit(2)
                    Text(plan.words)
                        .font(GojoFont.body(17))
                        .foregroundStyle(GojoColor.inkSoft)
                        .multilineTextAlignment(.center)
                    VStack(spacing: 10) {
                        ForEach(habits.indices, id: \.self) { i in
                            let h = habits[i]
                            row(icon: h.icon, tile: Color(hex: h.tile), title: h.title,
                                sub: "\(h.time == .anytime ? "Any time" : h.time.rawValue), \(h.duration)", why: h.reason)
                                .offset(y: shown ? 0 : -34)
                                .scaleEffect(shown ? 1 : 0.92)
                                .opacity(shown ? 1 : 0)
                                .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.35 + Double(i) * 0.22), value: shown)
                        }
                        ForEach(own.indices, id: \.self) { i in
                            row(icon: "icon-star", tile: Color(hex: 0xE8EDFE), title: own[i], sub: "Your own") {
                                Button {
                                    Haptics.tap()
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { _ = own.remove(at: i) }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 13, weight: .heavy))
                                        .foregroundStyle(GojoColor.inkSoft)
                                        .frame(width: 44, height: 44)
                                }
                                .accessibilityLabel("Remove \(own[i])")
                            }
                            .transition(.scale(scale: 0.9).combined(with: .opacity))
                        }
                        if own.count < Self.ownMax { addRow }
                    }
                    .padding(.top, 6)
                }
                .padding(.top, 8)
            }
            PrimaryButton(title: "Let's go", action: { add(); onStart() })
                .padding(.top, 12)
        }
        .padding(24)
        .animation(.easeOut(duration: 0.25), value: typing)
        .onAppear { shown = true }
        .filmed { n in if n == 1 { onStart() } }
        .task {
            for i in habits.indices {               // a bump as each one lands
                try? await Task.sleep(nanoseconds: i == 0 ? 600_000_000 : 220_000_000)
                guard !Task.isCancelled else { return }
                Haptics.typeTick()
            }
        }
    }

    @ViewBuilder private var addRow: some View {
        if adding {
            HStack(spacing: 10) {
                TextField(plan.ownHint, text: $text)
                    .font(Theme.font(17, .heavy, scales: false))
                    .foregroundStyle(GojoColor.ink)
                    .focused($typing)
                    .submitLabel(.done)
                    .onSubmit(add)
                    .onChange(of: text) { if text.count > 40 { text = String(text.prefix(40)) } }
                Button(action: add) {
                    Text("Add")
                        .font(Theme.font(16, .heavy, scales: false))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .frame(height: 40)
                        .background(Capsule().fill(clean.isEmpty ? GojoColor.orange.opacity(0.4) : GojoColor.orange))
                }
                .disabled(clean.isEmpty)
            }
            .padding(.leading, 18)
            .padding(.trailing, 12)
            .frame(height: 74)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(GojoColor.orange, lineWidth: 2))
        } else {
            Button {
                Haptics.tap()
                adding = true
                typing = true
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundStyle(Theme.action)
                        .frame(width: 50, height: 50)
                        .background(Circle().fill(Theme.periWash))
                    Text("Add my own")
                        .font(Theme.font(17, .heavy, scales: false))
                        .foregroundStyle(Theme.action)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .frame(height: 74)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Theme.periWash.opacity(0.5)))
            }
            .buttonStyle(PressScale())
            .opacity(shown ? 1 : 0)
            .animation(.easeOut(duration: 0.4).delay(0.5 + Double(habits.count) * 0.22), value: shown)
        }
    }

    private func add() {
        guard !clean.isEmpty, own.count < Self.ownMax else { adding = false; typing = false; return }
        Haptics.tap()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { own.append(clean) }
        text = ""
        adding = false
        typing = false
    }

    private func row<Trailing: View>(icon: String, tile: Color, title: String, sub: String, why: String? = nil,
                                     @ViewBuilder trailing: () -> Trailing = { EmptyView() }) -> some View {
        HStack(spacing: 14) {
            Image(icon).resizable().scaledToFit()
                .frame(width: 30, height: 30)
                .frame(width: 50, height: 50)
                .background(Circle().fill(tile))
            VStack(alignment: .leading, spacing: why == nil ? 2 : 0) {
                Text(title)
                    .font(Theme.font(17, .heavy, scales: false))
                    .foregroundStyle(GojoColor.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(sub)
                    .font(Theme.font(14, .semibold, scales: false))
                    .foregroundStyle(GojoColor.inkSoft)
                // Why this one: something they said.
                if let why {
                    Text(why)
                        .font(Theme.font(14, .heavy, scales: false))
                        .foregroundStyle(Theme.action)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            Spacer(minLength: 0)
            trailing()
        }
        .padding(.horizontal, 16)
        .frame(height: why == nil ? 74 : 80)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(hex: 0xEBEDF2), lineWidth: 2))
        .accessibilityElement(children: .combine)
    }
}
