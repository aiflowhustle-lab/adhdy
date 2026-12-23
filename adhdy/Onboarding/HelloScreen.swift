import SwiftUI

/// "When should Mei say hi?" (owner, 2026-12-16). The only place the welcome asks about
/// notifications: what they look like, when they come, and an easy way to say no. The system's own
/// question comes only after a time is picked. Opens over the plan screen from its hello row (2026-12-23).
struct HelloTimeScreen: View {
    /// The time picked already, from how they sleep, and why (2026-12-23).
    var suggested: TimeOfDay? = nil
    var why: String? = nil
    /// True when Mei may say hi, false when the phone said no, nil for "No thanks".
    var onDone: (Bool?) -> Void
    @EnvironmentObject private var store: HabitStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var picked: MeiHello.Time?
    @State private var asking = false
    @State private var shown = false
    @State private var tap = 0

    private var cue: WelcomeMei.Cue {
        guard tap > 0 else { return .hello }
        switch picked {
        case .afternoon: return .afternoon
        case .evening: return .evening
        default: return .morning
        }
    }

    private var first: MeiHello.Time {
        switch suggested {
        case .afternoon: return .afternoon
        case .evening: return .evening
        default: return .morning
        }
    }

    private var sample: String {
        switch picked {
        case .morning: return "Good morning. One small thing to start?"
        case .evening: return "There's still time for one small thing."
        default: return "No rush. One small thing today?"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    VStack(spacing: 8) {
                        Text("When should Mei say hi?")
                            .font(Theme.font(27, .black, scales: false))
                            .foregroundStyle(GojoColor.ink)
                            .accessibilityAddTraits(.isHeader)
                        Text("One message a day, only if nothing is ticked yet.")
                            .font(Theme.font(16, .semibold, scales: false))
                            .foregroundStyle(GojoColor.inkSoft)
                        // Its room stays when another time is picked, so nothing jumps.
                        if let why {
                            Text(why)
                                .font(Theme.font(15, .heavy, scales: false))
                                .foregroundStyle(Theme.action)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .opacity(tap == 0 || picked == first ? 1 : 0)
                                .accessibilityHidden(picked != first)
                        }
                    }
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                    // Mei acts out the time: a yawn and a stretch, a wink, a sleepy nod.
                    WelcomeMei(width: Phone.small ? 66 : 126, cue: cue, beat: tap)
                        .padding(.top, Phone.small ? 4 : 14)

                    banner
                        .keyframeAnimator(initialValue: 0.0, trigger: tap) { view, k in
                            view.scaleEffect(1 - 0.06 * k).offset(y: -14 * k)
                        } keyframes: { _ in
                            CubicKeyframe(reduceMotion ? 0 : 1, duration: 0.1)
                            SpringKeyframe(0, duration: 0.5, spring: .init(response: 0.32, dampingRatio: 0.55))
                        }
                        .padding(.top, -10)         // the message hangs on Mei's feet
                        .padding(.bottom, Phone.small ? 12 : 20)

                    VStack(spacing: 10) {
                        ForEach(Array(MeiHello.Time.allCases.enumerated()), id: \.element.id) { n, time in
                            let on = picked == time
                            Button {
                                Haptics.tap()
                                withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.6)) {
                                    picked = time
                                    tap += 1
                                }
                            } label: {
                                AnswerCard(option: .init(id: time.id, emoji: time.icon, title: time.title, subtitle: time.clock),
                                           on: on, minHeight: Phone.small ? 60 : 70)
                            }
                            .buttonStyle(PressableStyle())
                            .arrives(n, after: 0.2)
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, Phone.small ? 24 : 36)
                .padding(.bottom, 12)
            }
            .scrollBounceBehavior(.basedOnSize)

            PrimaryButton(title: "Say hi to me", systemImage: nil, isEnabled: picked != nil && !asking) {
                guard let picked else { return }
                asking = true
                // Whatever the person tells the system, the welcome goes on.
                MeiHello.turnOn(minutes: picked.minutes, store: store) { onDone($0) }
            }
            .padding(.horizontal, 24)
            .padding(.top, 6)
            Button {
                Haptics.tap()
                onDone(nil)
            } label: {
                Text("No thanks")
                    .font(Theme.font(16, .heavy, scales: false))
                    .foregroundStyle(GojoColor.inkSoft)
                    .frame(minWidth: 120, minHeight: 44)
            }
            .disabled(asking)
            .padding(.bottom, 8)
        }
        .filmed { n in
            if n > 3 { onDone(nil); return }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.6)) { picked = MeiHello.Time.allCases[n - 1]; tap += 1 }
        }
        .onAppear {
            if picked == nil { picked = first }
            withAnimation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.7).delay(0.35)) { shown = true }
        }
    }

    /// What a message looks like on the Lock Screen, with words for the picked time.
    private var banner: some View {
        HStack(spacing: 12) {
            Image("SplashCat")
                .resizable().scaledToFit()
                .padding(4)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.peri))
            VStack(alignment: .leading, spacing: 1) {
                HStack {
                    Text("Mei").font(Theme.font(15, .heavy, scales: false)).foregroundStyle(GojoColor.ink)
                    Spacer(minLength: 0)
                    Text(picked?.clock ?? "now")
                        .font(Theme.font(12, .semibold, scales: false))
                        .foregroundStyle(GojoColor.inkSoft)
                }
                Text(sample)
                    .font(Theme.font(14, .semibold, scales: false))
                    .foregroundStyle(GojoColor.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .id(sample)
                    .transition(.opacity)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(GojoColor.option))
        .scaleEffect(shown ? 1 : 0.8)
        .opacity(shown ? 1 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Example message from Mei: \(sample)")
    }
}
