# adhdy

An ADHD self-care pet app for iPhone. You care for yourself in tiny steps, and your cool cat in round sunglasses cheers you on.

Built with SwiftUI, SwiftData and StoreKit 2. iOS 17+. All data stays on the phone.

## Run it

1. Open `adhdy.xcodeproj` in Xcode 16 or newer.
2. Pick an iPhone simulator and press Run (⌘R).
3. To run on your own iPhone, select the `adhdy` target → Signing & Capabilities → pick your Team.

## Test the paywall in the simulator

1. Product → Scheme → Edit Scheme… → Run → Options.
2. Set **StoreKit Configuration** to `adhdy.storekit`.
3. Run. The paywall shows Cat Club Yearly ($39.99 with a 1-week free trial) and Monthly ($6.99).

Before release, create the same product IDs (`com.adhdy.premium.yearly`, `com.adhdy.premium.monthly`) in App Store Connect, and replace the placeholder privacy URL in `PaywallView.swift`.

To see onboarding again, use **Replay onboarding** at the bottom of the Cat tab (Debug builds only).

## Build plan

- [x] 1. Xcode project, tab bar, theme, color-changing cat
- [x] 2. Onboarding (20 screens, Jo the cat, paywall)
- [ ] 2b. Home check-in
- [ ] 3. Tiny steps, Fish Treats and cat mood
- [ ] 4. Focus timer and reminders
- [ ] 5. Shop and dress-up
- [ ] 6. Paywall (StoreKit 2)
- [ ] 7. Polish, app icon, privacy text, TestFlight
