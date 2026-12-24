# Mei

An ADHD-friendly habit app for iPhone (called Goj before; the code still uses that name). You tick off small goals, Mei, a white cat in round sunglasses, cheers, and you earn paws for trips and stars for outfits.

Built with SwiftUI only, no third-party packages. iOS 17+, iPhone, portrait, light mode. No account. Progress stays on the phone, with a copy in the person's own iCloud. Mei Plus is an optional subscription.

New here? Start with `CONTEXT.md`.

## Run it

1. Open `adhdy.xcodeproj` in Xcode 16 or newer (the project and scheme are still named `adhdy`).
2. Pick an iPhone simulator and press Run.
3. To run on your own iPhone, select the `adhdy` target, then Signing & Capabilities, and pick your Team.

From the command line:

```bash
xcodebuild -project adhdy.xcodeproj -scheme adhdy -destination 'platform=iOS Simulator,name=iPhone 17' build
```

## Where things are

`CONTEXT.md` is the short overview and where the work stands. `CLAUDE.md` holds the design rules and the full history. Design sources are in `design/`.
