# Goj

An ADHD-friendly habit app for iPhone. You tick off tiny habits, Goj (a white cat in round sunglasses) cheers, and you earn paws for his trips and outfits.

Built with SwiftUI only, no third-party packages. iOS 17+, iPhone, portrait, light mode. Everything is saved on the phone; there is no account and no network use. Version 1.0 is free, with no purchases.

## Run it

1. Open `adhdy.xcodeproj` in Xcode 16 or newer (the project and scheme are still named `adhdy`).
2. Pick an iPhone simulator and press Run.
3. To run on your own iPhone, select the `adhdy` target, then Signing & Capabilities, and pick your Team.

From the command line:

```bash
xcodebuild -project adhdy.xcodeproj -scheme adhdy -destination 'platform=iOS Simulator,name=iPhone 17' build
```

## What is in the app

- **Welcome:** a short quiz, a promise, and a pick of first tiny tasks, which become the first habits on Home.
- **Home:** today's habits three at a time, the week strip and streak, Goj, paws toward the next trip. Hold a habit to edit or delete it.
- **Quests:** the Chore Wheel and the Lucky Paw scratch card.
- **Me:** Goj club card, streak, trip, closet, quest collection, mood month, and settings (daily reminder, sounds, haptics, start over).

Debug builds add a "Preview onboarding" button at the bottom of Me, and holding the countdown on Quests refills spins and cards.

## Where things are

`CLAUDE.md` holds the design rules and the file map. Design sources are in `design/`.

## Before the App Store

The checklist is in the Claude Doc "Goj: App Store readiness audit". Still needed from the owner: privacy policy and support URLs, the App Store Connect record, screenshots, and a TestFlight run on a real iPhone.
