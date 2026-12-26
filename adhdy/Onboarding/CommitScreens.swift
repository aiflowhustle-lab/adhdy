import SwiftUI

/// The end of the welcome shows the plan itself (onboarding review, 2026-12-19): their name, the
/// first habits Home will start with, and "Add my own" for up to two of their own (owner, same day).
struct PlanReadyScreen: View {
    var name: String = ""
    var plan: StarterPlan
    @Binding var own: [String]
    var onStart: () -> Void
    private var habits: [StarterPlan.Goal] { plan.goals }
    /// Four goals: everything a little lower, so the rows under them are seen without scrolling.
    private var full: Bool { habits.count > 3 }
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
            ScrollViewReader { page in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    if !typing {
                        // Mei watches the plan land, then cheers.
                        WelcomeMei(width: Phone.small ? (full ? 54 : 62) : full ? 72 : 120, cue: own.isEmpty ? .watch : .love, beat: own.count,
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
                    VStack(spacing: 8) {
                        ForEach(habits.indices, id: \.self) { i in
                            let h = habits[i]
                            row(icon: h.icon, tile: Color(hex: h.tile), title: h.title,
                                sub: h.reason, time: h.time == .anytime ? "Any time" : h.time.rawValue, takes: h.duration)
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
                        if own.count < Self.ownMax { extras }
                    }
                    .padding(.top, 4)
                }
                .padding(.top, 8)
                .padding(.bottom, 4)
            }
            // The field being typed in comes up whole over the button, once the keyboard is there.
            .onChange(of: typing) {
                guard typing else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    withAnimation(.easeOut(duration: 0.25)) { page.scrollTo("own", anchor: .bottom) }
                }
            }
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

    private var extras: some View {
        addRow
            .id("own")
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Theme.periWash.opacity(0.5)))
            .padding(.top, 4)
            .opacity(shown ? 1 : 0)
            .animation(.easeOut(duration: 0.4).delay(0.5 + Double(habits.count) * 0.22), value: shown)
    }

    private func quiet<Content: View>(_ symbol: String, @ViewBuilder _ content: () -> Content) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .heavy))
                .foregroundStyle(Theme.action)
                .frame(width: 28)
                .accessibilityHidden(true)
            content()
        }
        .padding(.leading, 18)
        .padding(.trailing, 14)
        .frame(minHeight: 52)
        .contentShape(Rectangle())
    }

    @ViewBuilder private var addRow: some View {
        if adding {
            quiet("plus") {
                TextField(plan.ownHint, text: $text)
                    .font(Theme.font(16, .heavy, scales: false))
                    .foregroundStyle(GojoColor.ink)
                    .focused($typing)
                    .submitLabel(.done)
                    .onSubmit(add)
                    .onChange(of: text) { if text.count > 40 { text = String(text.prefix(40)) } }
                Button(action: add) {
                    Text("Add")
                        .font(Theme.font(15, .heavy, scales: false))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 36)
                        .background(Capsule().fill(clean.isEmpty ? GojoColor.orange.opacity(0.4) : GojoColor.orange))
                        .frame(height: 44)
                }
                .disabled(clean.isEmpty)
            }
        } else {
            Button {
                Haptics.tap()
                adding = true
                typing = true
            } label: {
                quiet("plus") {
                    Text("Add my own")
                        .font(Theme.font(16, .heavy, scales: false))
                        .foregroundStyle(Theme.action)
                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(PressScale())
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

    private func row<Trailing: View>(icon: String, tile: Color, title: String, sub: String?, time: String? = nil, takes: String = "",
                                     @ViewBuilder trailing: () -> Trailing = { EmptyView() }) -> some View {
        HStack(spacing: 12) {
            Image(icon).resizable().scaledToFit()
                .frame(width: 27, height: 27)
                .frame(width: 44, height: 44)
                .background(Circle().fill(tile))
            VStack(alignment: .leading, spacing: 1) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(Theme.font(17, .heavy, scales: false))
                        .foregroundStyle(GojoColor.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .layoutPriority(1)
                    Spacer(minLength: 0)
                    if let time { small(time) }
                }
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    // Why this one: something they said.
                    if let sub {
                        Text(sub)
                            .font(Theme.font(14, .heavy, scales: false))
                            .foregroundStyle(time == nil ? GojoColor.inkSoft : Theme.action)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .layoutPriority(1)
                    }
                    Spacer(minLength: 0)
                    if time != nil { small(takes) }
                }
            }
            trailing()
        }
        .padding(.horizontal, 14)
        .frame(height: full ? (Phone.small ? 57 : 62) : 66)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(hex: 0xEBEDF2), lineWidth: 2))
        .accessibilityElement(children: .combine)
    }

    private func small(_ words: String) -> some View {
        Text(words)
            .font(Theme.font(13, .bold, scales: false))
            .foregroundStyle(GojoColor.inkSoft)
            .lineLimit(1)
            .fixedSize()
    }
}
