import SwiftUI

#if DEBUG
// Home does the taps by itself to be filmed (debug builds only).
extension HomeView {
    /// `-debug.play tick|steps|low|day|goal`: does the taps by itself when `FilmCue` says so, to film the
    /// motion (`tabs` is in `GojRootView`).
    func playForCamera() {
        guard let name = FilmCue.name, !name.hasPrefix("mood"), name != "tabs", name != "me", name != "taste", name != "keepsake" else { return }
        FilmCue.wait {
            func at(_ t: Double, _ run: @escaping () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + t, execute: run) }
            switch name {
            case "tick":
                for h in store.currentBatch where h.isDoneToday { store.toggle(h) }
                at(1) { if let h = store.currentBatch.first(where: { !$0.isDoneToday }) { kick(card: h.id); tick(h) } }
            case "steps":
                if var h = store.currentBatch.first {
                    if h.isDoneToday { store.toggle(h) }
                    h = store.habits.first { $0.id == h.id } ?? h
                    h.steps = ["Find the glass", "Fill it up", "Drink it"]
                    store.update(h)
                    for _ in 0..<2 { store.undoStep(h) }
                    at(0.5) { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { openSteps = h.id } }
                }
                for i in 0..<3 { at(1.5 + Double(i) * 1.3) { NotificationCenter.default.post(name: StepBox.filmTap, object: nil) } }
            case "low":
                for h in store.habits where h.isDoneToday { store.toggle(h) }
                at(0.5) { withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.startLowDay() } }
                at(2) { endLow() }
            case "goal":        // each cue is a step: open, another area, an idea, "Add"
                let step = filmStep % 4
                filmStep += 1
                if step == 0 { addTapped() } else { NotificationCenter.default.post(name: AddHabitView.filmTap, object: step) }
            case "two":                         // two goals one second apart, the first one finishing a trip
                for h in store.currentBatch where h.isDoneToday { store.toggle(h) }
                store.openGifts()
                store.addPaws(max(0, store.pawsPerTrip - store.paws - 5))
                for i in 0..<2 { at(1 + Double(i)) { if let h = store.currentBatch.first(where: { !$0.isDoneToday }) { kick(card: h.id); tick(h) } } }
            case "undo":                        // a tick that finishes a trip, taken back two seconds later
                for h in store.currentBatch where h.isDoneToday { store.toggle(h) }
                store.openGifts()
                store.addPaws(max(0, store.pawsPerTrip - store.paws - 5))
                at(1) { if let h = store.currentBatch.first(where: { !$0.isDoneToday }) { tick(h) } }
                at(3) { undo() }
            case "set":                         // all three, one after the other, then three more
                for h in store.currentBatch where h.isDoneToday { store.toggle(h) }
                for i in 0..<3 { at(1 + 1.4 * Double(i)) { if let h = store.currentBatch.first(where: { !$0.isDoneToday }) { kick(card: h.id); tick(h) } } }
                at(17) { withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { store.showNextSet() } }
            case "journey": openJourney()       // the next cues are the journey's own
            case "journeytrip":                 // one tick from the next place: the tick, the way there, the gift
                for h in store.currentBatch where h.isDoneToday { store.toggle(h) }
                store.openGifts()
                store.addPaws(max(0, store.pawsPerTrip - store.paws - 5))
                UserDefaults.standard.set(Double(store.tripIndex) + 0.55, forKey: JourneyView.seenKey)
                at(1) { if let h = store.currentBatch.first(where: { !$0.isDoneToday }) { kick(card: h.id); tick(h) } }
            case "day":
                at(0.5) { go(to: cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: Date()))!) }
                at(2) { go(to: cal.startOfDay(for: Date())) }
            default: break
            }
        }
    }
}
#endif
