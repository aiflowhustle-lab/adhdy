import SwiftUI
import XCTest
@testable import adhdy

/// The whole welcome, screen by screen, with its real buttons (pressed the way VoiceOver does it).
@MainActor
final class WelcomeTests: XCTestCase {
    private var window: UIWindow!
    private var finished = false
    private var store: HabitStore!
    private var kept: [String: Any] = [:]
    private let ours = ["adhdy.didOnboard", WelcomeDraft.key, StarterFix.ownKey, "goj.profileName", MeiPronoun.key, MeiName.key, GojCoat.key,
                        "adhdy.answer.wakeup", "adhdy.answer.energy", "adhdy.answer.goal", "adhdy.answer.blockers", "adhdy.answer.sleep", "adhdy.answer.support"]
                        + RelateStatement.all.map { "adhdy.answer.\($0.id)" }

    override func setUp() async throws {
        let d = UserDefaults.standard
        for k in ours { kept[k] = d.object(forKey: k); d.removeObject(forKey: k) }
        d.set(true, forKey: "adhdy.didOnboard")            // the app behind stays out of it
        store = HabitStore(defaults: UserDefaults(suiteName: "goj.tests.\(UUID().uuidString)")!, live: false)
        // SwiftUI only describes its buttons while something is listening, as VoiceOver would.
        if let lib = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW), let f = dlsym(lib, "_AXSSetAutomationEnabled") {
            unsafeBitCast(f, to: (@convention(c) (Int32) -> Void).self)(1)
        }
    }

    override func tearDown() async throws {
        window?.isHidden = true
        window = nil
        for k in ours { if let v = kept[k] { UserDefaults.standard.set(v, forKey: k) } else { UserDefaults.standard.removeObject(forKey: k) } }
    }

    // MARK: Helpers

    private func open() {
        finished = false
        window?.isHidden = true
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first!
        window = UIWindow(windowScene: scene)
        window.windowLevel = .alert
        window.rootViewController = UIHostingController(rootView: OnboardingFlowView { [weak self] in self?.finished = true }.environmentObject(store))
        window.makeKeyAndVisible()
    }

    private func elements(_ o: NSObject, _ out: inout [NSObject], _ depth: Int = 0) {
        guard depth < 60 else { return }
        if let v = o as? UIView, v.isHidden || v.accessibilityElementsHidden { return }
        if o.isAccessibilityElement { out.append(o) }
        let kids = (o.accessibilityElements as? [NSObject]) ?? []
        for k in kids { elements(k, &out, depth + 1) }
        if kids.isEmpty, let v = o as? UIView { for k in v.subviews { elements(k, &out, depth + 1) } }
    }
    private var onScreen: [NSObject] { var out: [NSObject] = []; elements(window, &out); return out }
    private var words: [String] { onScreen.compactMap(\.accessibilityLabel) }

    private func find(_ label: String) -> NSObject? {
        onScreen.first { $0.accessibilityLabel == label } ?? onScreen.first { $0.accessibilityLabel?.hasPrefix(label) == true }
    }

    private func see(_ label: String, within s: Double = 8, file: StaticString = #filePath, line: UInt = #line) async throws {
        let end = Date().addingTimeInterval(s)
        while find(label) == nil {
            if Date() > end { XCTFail("never saw \"\(label)\", on screen: \(words)", file: file, line: line); throw CancellationError() }
            try await Task.sleep(for: .seconds(0.1))
        }
    }

    private func press(_ label: String, file: StaticString = #filePath, line: UInt = #line) async throws {
        try await see(label, file: file, line: line)
        try await Task.sleep(for: .seconds(0.35))
        let e = find(label)
        XCTAssertTrue(e?.accessibilityActivate() == true, "could not press \(label)", file: file, line: line)
        try await Task.sleep(for: .seconds(0.55))
    }

    // MARK: Walks


    /// From the first card to the first question. Returns the screens seen.
    private func meet() async throws -> Int {
        try await see("Pick your Mei"); try await Task.sleep(for: .seconds(1))
        try await press("That's my Mei")
                try await see("Tap the card to tick it", within: 12)
        XCTAssertTrue(onScreen.contains { $0.accessibilityLabel == "Tap the card to tick it" && $0.accessibilityActivate() })
        try await see("Let's go", within: 12)
        try await press("Let's go")
        try await see("Is Mei a she or a he?")
        try await press("She"); try await press("Next")
        try await see("Want to give Mei a nickname?")
        try await press("Keep Mei")
        try await see("I'm Mei")
        try await press("Skip")
        try await see("Nice to meet you!")
        try await press("Continue")
        try await press("Continue")
        return 6
    }


    private func questions(_ picks: [String], blockers: [String]) async throws -> Int {
        for (q, pick) in zip(["How long do you usually sleep?", "How long does it take to get out of bed?", "How's your energy during the day?", "What would make your life better?", "Who's got your back?"], picks) {
            try await see(q); try await Task.sleep(for: .seconds(0.8))
            try await press(pick)
        }
        try await see("What gets in your way?")
        for b in blockers { try await press(b) }
        try await press("Continue")
        return 6
    }

    /// Answers every card. Returns how many there were.
    private func cards(_ yes: (Int) -> Bool) async throws -> Int {
        try await see("Do you relate to the statement below?")
        var n = 0
        try await Task.sleep(for: .seconds(0.8))
        while find("Do you relate to the statement below?") != nil, n < 9 {
            try await press(yes(n) ? "Yes" : "No")
            n += 1
            try await Task.sleep(for: .seconds(0.7))
        }
        return n
    }

    private func plan() async throws { try await see("Here's your plan", within: 14); try await Task.sleep(for: .seconds(2)) }

    func testAllYes() async throws {
        open()
        let start = Date()
        var n = try await meet() + questions(["Less than 6 hours", "More than 30 minutes", "Low", "Feeling calmer", "Not many"], blockers: ["My ADHD brain", "Low motivation", "No plan for the day", "Not enough time"])
        n += try await cards { _ in true }
        try await see("Mei's got you"); try await Task.sleep(for: .seconds(2.5))
        try await press("Continue")
        try await see("When should Mei say hi?", within: 14); try await Task.sleep(for: .seconds(1))
        XCTAssertNotNil(find("Afternoon, because you sleep less than 6 hours."))
        XCTAssertFalse(UserDefaults.standard.bool(forKey: GojPrefs.reminderOnKey), "nothing is on before it is asked for")
        try await press("No thanks")
        XCTAssertFalse(UserDefaults.standard.bool(forKey: GojPrefs.reminderOnKey))
        try await plan()
        n += 4
        print("WELCOME all yes: \(n) screens, \(Int(Date().timeIntervalSince(start))) s")
        XCTAssertNil(find("Your name"), "asked on its own screen")
        try await press("Let's go")
        XCTAssertTrue(finished)
        XCTAssertNil(WelcomeDraft.saved)
        let d = UserDefaults.standard
        XCTAssertEqual(RelateStatement.all.filter { d.string(forKey: "adhdy.answer.\($0.id)") == "yes" }.count, RelateStatement.ready.count)
        XCTAssertEqual(d.string(forKey: "adhdy.answer.support"), "few")
    }

    func testAllNoStillShowsMeisGotYou() async throws {
        UserDefaults.standard.set("yes", forKey: "adhdy.answer.relateYes"); open()
        _ = try await meet(); _ = try await questions(["6 to 8 hours", "Under 10 minutes", "High", "Not sure yet", "Lots of people"], blockers: ["Nothing, I'm ready"])
        let asked = try await cards { _ in false }
        XCTAssertEqual(asked, RelateStatement.ready.count, "every picture card is asked")
        try await see("Mei's got you"); try await see("Every brain is different")
        try await press("Continue")
        try await see("When should Mei say hi?", within: 14)
        try await press("No thanks")
        try await plan()
        try await press("Let's go")
        XCTAssertTrue(finished)
        XCTAssertNil(UserDefaults.standard.string(forKey: "adhdy.answer.relateYes"), "answers from an older welcome are gone")
    }

    /// Back through the cards to the questions, another answer, and on again; then closed and opened.
    func testBackAndForthAndClosedOnTheCards() async throws {
        open()
        _ = try await meet()
        _ = try await questions(["6 to 8 hours", "10 to 20 minutes", "Medium", "Moving more", "A few people"], blockers: ["Not enough time"])
        try await see("Do you relate to the statement below?")
        XCTAssertNotNil(find("My chair holds more clothes than my closet."))
        try await press("Yes"); try await Task.sleep(for: .seconds(0.6))
        try await press("Back"); try await see("My chair holds more clothes than my closet.")
        try await press("Back"); try await see("What gets in your way?")
        try await press("Not enough time"); try await press("No plan for the day"); try await press("Continue")
        try await see("My chair holds more clothes than my closet.")
        try await press("Yes"); try await Task.sleep(for: .seconds(0.6))
        open()                                                       // closed here and opened again
        try await see("Do you relate to the statement below?")
        XCTAssertNil(find("My chair holds more clothes than my closet."), "on at the second card")
    }

    /// Opened again on the second card, with a Yes on the first; then again on the plan.
    func testGoesOnWhereItWasClosed() async throws {
        WelcomeDraft(index: 12, answers: ["sleep": "6to8", "support": "some", "wakeup": "10to20", "energy": "medium", "goal": "active"], multi: ["blockers": ["plan"]],
                     relate: ["relate_chair": true], name: "Sam", own: []).save()
        open()
        try await see("Do you relate to the statement below?")
        XCTAssertNil(find("My chair holds more clothes than my closet."), "on at the second card")
        _ = try await cards { _ in false }
        try await see("Mei's got you"); try await see("Put 5 things away")
        try await press("Continue")
        try await see("When should Mei say hi?", within: 14)
        try await press("No thanks")
        try await plan()
        open()
        try await plan()
        XCTAssertNotNil(find("Put 5 things away"))
        XCTAssertNotNil(find("Here's your plan, Sam."))
        XCTAssertNil(find("Back"))
        try await press("Let's go")
        XCTAssertTrue(finished)
    }
}
