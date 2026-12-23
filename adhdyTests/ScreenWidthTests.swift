import SwiftUI
import XCTest
@testable import adhdy

/// A page that scrolls up and down must never slide sideways: its content may not be wider than the
/// screen (owner's iPhone, 2026-12-22: the streak screen could be dragged left and right).
@MainActor
final class ScreenWidthTests: XCTestCase {
    func testTheStreakScreenNeverSlidesSideways() async throws {
        let name = "goj.tests.\(UUID().uuidString)"
        let store = HabitStore(defaults: UserDefaults(suiteName: name)!, live: false)
        defer { UserDefaults().removePersistentDomain(forName: name) }
        if let h = store.habits.first { store.applyTicks((0..<12).map { (h.id, Date().addingTimeInterval(-Double($0) * 86_400)) }) }
        store.wear(.scarf)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        for width in [320.0, 375, 402] {
            let window = UIWindow(windowScene: scene)
            window.frame = CGRect(x: 0, y: 0, width: width, height: 812)
            window.rootViewController = UIHostingController(rootView: StreakView(shownDay: Date(), onPickDay: { _ in }).environmentObject(store))
            window.isHidden = false
            defer { window.isHidden = true }
            for _ in 0..<8 {
                try await Task.sleep(for: .seconds(0.25))
                let pages = scrolls(in: window)
                XCTAssertFalse(pages.isEmpty)
                for page in pages {
                    XCTAssertLessThanOrEqual(page.contentSize.width, page.bounds.width + 0.01)
                    XCTAssertFalse(page.alwaysBounceHorizontal)
                    page.contentOffset = CGPoint(x: 90, y: 120)          // as a finger dragging both ways would
                    XCTAssertEqual(page.contentOffset, CGPoint(x: 0, y: 120))
                }
            }
        }
    }

    private func scrolls(in view: UIView) -> [UIScrollView] {
        (view as? UIScrollView).map { [$0] } ?? view.subviews.flatMap(scrolls)
    }
}
