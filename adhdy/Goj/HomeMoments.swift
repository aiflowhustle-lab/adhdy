import StoreKit
import SwiftUI

// What moves on Home by itself: Mei's hello, the day's first mood check-in, a tick and its celebration, and
// the big moments that wait. The decisions are in `HomeTurns.swift`; the page itself is `HomeView.swift`.

extension HomeView {
    func play(_ steps: [(GojPet.Face, Double)]) {
        playSteps = steps
        playID += 1
    }

    /// Goj coming back from the trip that just finished (or whose gift is still waiting).
    func tripMoment() -> GojMoment {
        .trip(trips: store.tripIndex, stars: store.giftStars,
              souvenir: (1...Souvenir.all.count).contains(store.tripIndex) ? Souvenir.all[store.tripIndex - 1] : nil)
    }

    /// The journey grows out of the paws bar; with the bar scrolled away it slides up like any page.
    func openJourney(arriving: Bool = false) {
        let barFrame = spots["bar"] ?? .zero
        let seen = barFrame.minY > 40 && barFrame.maxY < UIScreen.main.bounds.height - 60
        journeyFrom = seen && !reduceMotion ? barFrame : nil
        journeyArrives = arriving
        var quiet = Transaction()
        quiet.disablesAnimations = journeyFrom != nil
        withTransaction(quiet) { showJourney = true }
    }

    /// The app was closed while Sit with Mei was running: back to the timer, or nobody could find it.
    func reopenFocus() {
        guard store.focusSession != nil, !coverUp else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {      // after the opening screen has gone
            if store.focusSession != nil, !coverUp, shortcut == nil { showFocus = true }
        }
    }

    /// Once a day, a moment after Home shows: a yawn and stretch in the morning, a wave later,
    /// open arms after two or more days away. At night he is asleep instead. Never guilt.
    func greet() {
        awayDays = 0
        let today = cal.startOfDay(for: Date())
        guard greetedDay != today.timeIntervalSinceReferenceDate else { return }
        greetedDay = today.timeIntervalSinceReferenceDate
        let last = lastOpenDay > 0 ? Date(timeIntervalSinceReferenceDate: lastOpenDay) : nil
        lastOpenDay = today.timeIntervalSinceReferenceDate
        var away = last.map { cal.dateComponents([.day], from: $0, to: today).day ?? 0 } ?? 1
        var morning = MeiLines.Part.now == .morning
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "debug.gojGreet") {
        case "back": away = 3
        case "week": away = 8
        case "morning": away = 1; morning = true
        case "hello": away = 1; morning = false
        default: break
        }
        #endif
        awayDays = away
        guard !isNight, away >= 1 else { return }

        if away >= 7 {
            // A week or more away: the hug gets its own screen.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { if isToday, moment == nil, !coverUp { moment = .hug } }
            return
        }
        let steps = HomeHello.steps(away: away, morning: morning, asks: line == MeiMood.of().ask ? MeiMood.of().face : nil,
                                    giftWaits: store.giftsReady > 0)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {      // after the opening screen has gone
            guard isToday, !cheering, dailyMood == nil else { return }     // the mood check-in is a hello of its own
            play(steps)
            celebrationID += 1
            let cid = celebrationID
            cheer = line            // the visit's own line: nothing changes when the hello is over
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                guard cid == celebrationID else { return }
                withAnimation(.easeInOut) { cheer = nil }
            }
        }
    }

    // MARK: The day's first mood check-in

    /// One full screen for each opening: either the mood, or what else is due. `DailyMood.door` decides.
    func askMood(after wait: Double) {
        #if DEBUG
        if let film = FilmCue.name, !film.hasPrefix("mood") { return }
        // `-debug.play moodday`: each cue is the next tap: close the big screen, the small card, the pick.
        if FilmCue.name == "moodday" {
            FilmCue.wait {
                filmStep += 1
                if moment != nil { moment = nil }
                else if dailyMood != nil { NotificationCenter.default.post(name: DailyMoodView.filmTap, object: nil) }
                else if daily.hasCard() { openMood(.home) }
            }
        }
        #endif
        let away = awayDays
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) {
            var facts = DailyMood.Facts()
            facts.shownOn = daily.shownOn
            facts.checkedIn = store.moodToday != nil
            facts.firstDay = cal.isDateInToday(store.startDate)
            facts.bigOneDue = bigOneDue || away >= 7
            facts.cameToDo = daily.cameToDo()
            facts.busy = coverUp || cheering || cheer != nil || shortcut != nil || showSouvenirs || !isToday || !daily.isFresh()
            facts.onBreak = store.breakUntil != nil
            facts.active = UIApplication.shared.applicationState != .background
            #if DEBUG
            if UserDefaults.standard.string(forKey: "debug.gojMoment") != nil { facts.bigOneDue = true }
            #endif
            switch DailyMood.door(facts) {
            case .full: openMood(SplashView.isUp ? .splash : .home)
            case .card: inviteWhenCalm()
            case .later, .none: break
            }
        }
    }

    /// Something with its own screen is waiting to be shown on this opening.
    private var bigOneDue: Bool {
        owesBig || extraDue || store.focusSession != nil
    }

    func openMood(_ start: DailyMoodShow.Start) {
        guard !coverUp else { return }
        daily.markShown()
        toTop += 1                  // Home's face and Mei have to be where the ending flies to
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            guard !coverUp else { return }
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) { dailyMood = DailyMoodShow(start: start, button: spots["mood"], mei: spots["mei"]) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { daily.dropCard() }
        }
    }

    /// The small card, once nothing has been open, playing or on its way for a moment. What was due
    /// goes first; if it never comes (it can wait for a better time), the card stops waiting for it.
    private func inviteWhenCalm() {
        calmWait?.cancel()
        calmWait = Task { @MainActor in
            var calm = 0, waited = 0
            while calm < 3 {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled, store.moodToday == nil, daily.shownOn != HabitStore.dayKey(Date()) else { return }
                waited += 1
                let free = isToday && !coverUp && shortcut == nil && !showSouvenirs && !cheering && cheer == nil
                    && UIApplication.shared.applicationState == .active
                calm = free && (!bigOneDue || waited > 30) ? calm + 1 : 0
            }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) { daily.showCard() }
        }
    }

    /// At the pick: saved at once. Home already says Mei's line behind the moment; the paws wait.
    func savedMood(_ mood: Mood) {
        shownPaws = store.paws
        shownTrip = store.tripIndex
        moodPaws = store.checkIn(mood)
        celebrationID += 1
        cheer = mood.line
    }

    /// The picked face has landed beside "Today" and Mei is back in place.
    func moodDone(_ mood: Mood?) {
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) { dailyMood = nil }
        hadExtra = true             // nothing else big right behind it
        guard let mood else { return }
        moodLanded += 1
        say(mood.line, face: mood.homeFace, for: 3, spoken: false)
        let cid = celebrationID
        if moodPaws > 0, !mood.isHard, !reduceMotion { flyMoodPaws(cid) } else {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { shownPaws = nil; shownTrip = nil }
        }
        if !mood.isHard { DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { tellWaitingFind() } }
    }

    /// "+5" from the face up to the level bar, as from a tick.
    private func flyMoodPaws(_ cid: Int) {
        fly(from: spots["mood"], amount: moodPaws, for: 0.8)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
            guard cid == celebrationID else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { shownPaws = nil; shownTrip = nil }
            pawLanded += 1
            Haptics.tap()
        }
    }

    // MARK: Ticking + celebration

    func tick(_ habit: Habit) {
        let wasDone = habit.isDoneToday
        let before = store.paws
        let tripBefore = store.tripIndex
        let totalBefore = store.pawsEver
        let left = store.currentBatch.filter { !$0.isDoneToday }
        let finishesSet = left.count == 1 && left[0].id == habit.id
        var finishedTrip = false
        if !wasDone {
            // The bar and Mei's words hold still until the celebration changes them; without this the
            // new trip's numbers and the next idle line flash for a frame.
            shownPaws = before
            shownTrip = tripBefore
            if cheer == nil { cheer = line }
        }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            finishedTrip = store.toggle(habit)
        }
        if wasDone { return stopParty() }       // un-ticked: no party, and one that was on its way is off
        // After the cheer: a dance and a proud pose for the whole set, the coin on a big streak day, or
        // Mei's mood of the day, taken care of by the first tick.
        let after = TickParty.faces(finishesSet: finishesSet, dayDoneNext: store.owedDayDone != nil, bigStreak: store.owedStreak() != nil,
                                    helpsMei: store.tickHelpsMei, thanks: MeiMood.of().thanksFace, still: reduceMotion)
        // What this tick really earned: 5 for the habit, more when it also finished a daily bonus.
        let earned = store.pawsEver - totalBefore
        celebrate(habit, pawsBefore: before, tripBefore: tripBefore, earned: max(earned, store.pawsPerHabit),
                  bigger: finishedTrip, then: after,
                  words: store.lowHabit?.id == habit.id ? "That's enough for today. It counts as a full day." : nil)
    }

    /// Everything a tick started stops: a wrong tap was taken back, or she is asked to sit down with you.
    func stopParty() {
        Haptics.tap()
        celebrationID += 1
        undoFor = nil
        peek = nil
        flyers = []
        withAnimation(.easeOut(duration: 0.2)) {
            cheering = false
            crouch = false
            shownPaws = nil
            shownTrip = nil
            cheer = nil
        }
        play([(.lookDown, 0.8)])
        if owesBig { showNext(after: 2) }
    }

    /// A habit done yesterday and ticked now: the usual cheer, and the streak it saved.
    func tickYesterday(_ habit: Habit) {
        let wasDone = store.isDone(habit, on: day)
        let first = store.wins(on: day) == 0
        let before = store.paws, tripBefore = store.tripIndex, totalBefore = store.pawsEver
        if !wasDone {
            shownPaws = before
            shownTrip = tripBefore
            if cheer == nil { cheer = line }
        }
        var finishedTrip = false
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { finishedTrip = store.toggleYesterday(habit) }
        if wasDone { return stopParty() }
        let days = store.streak
        celebrate(habit, pawsBefore: before, tripBefore: tripBefore,
                  earned: max(store.pawsEver - totalBefore, store.pawsPerHabit), bigger: finishedTrip,
                  words: first && days > 1 ? "Got it. Your streak is \(days) days." : "Got it. That counts.")
    }

    /// One chain, so the eye has one place to go at a time (2026-12-26; before, the card, the jump, the
    /// confetti and the bowl all began at once): the card is ticked, the paws fly, Mei looks down and
    /// crouches, they land, and then she jumps.
    private func celebrate(_ habit: Habit, pawsBefore: Int, tripBefore: Int, earned: Int, bigger: Bool,
                           then after: [(GojPet.Face, Double)] = [], words: String? = nil) {
        celebrationID += 1
        let cid = celebrationID
        let flight = reduceMotion ? 0.0 : 0.8
        // Worked out now, said when the paws land. A daily bonus is named, so the extra paws are felt.
        let said = TickParty.words(tripDone: bigger, own: words, bonus: earned - store.pawsPerHabit, cheer: store.cheerLine())

        Haptics.typeTick()
        offerUndo(habit)
        if !reduceMotion, !cheering {
            play([(.lookDown, flight + 0.3)])
            withAnimation(.easeOut(duration: 0.22).delay(flight - 0.3)) { crouch = true }
        }

        // "+5" floats from the check button up to the level bar, then the number changes.
        shownPaws = pawsBefore
        shownTrip = tripBefore
        fly(from: spots["check-\(habit.id)"], amount: earned, for: flight)
        DispatchQueue.main.asyncAfter(deadline: .now() + flight + 0.03) {
            guard cid == celebrationID else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { shownPaws = nil; shownTrip = nil }
            withAnimation(.easeInOut(duration: 0.25)) { cheer = said }
            Haptics.success()
            Chime.shared.play()
            confetti += 1
            cheerFace = [.cheer, .cheer2, .cheer3].filter { $0 != cheerFace }.randomElement() ?? .cheer
            cheering = true
            guard !reduceMotion else { return }
            pawLanded += 1
            withAnimation(.spring(response: 0.22, dampingFraction: 0.45)) { bounce = true; crouch = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.5)) { bounce = false }
            }
            peekOver(habit)
        }
        // The day's three are posted right after her jump.
        DispatchQueue.main.asyncAfter(deadline: .now() + flight + 0.65) {
            if cid == celebrationID, isToday, !coverUp, store.owedDayDone != nil { postDay() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + flight + 2.2) {
            guard cid == celebrationID else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { cheering = false }
            guard !coverUp else { return }      // a find waits until Home is back (`tellWaitingFind`)
            // A dot on the road was reached: Mei tells what was there, once the cheer is over.
            let find = store.takeFind()
            if let find { tell(find) }
            let acts = (find == nil ? [] : [(GojPet.Face.surprised, 0.9)]) + after
            if !acts.isEmpty { play(acts) }
            // A find gets time to be read before the line goes back or a big moment opens.
            DispatchQueue.main.asyncAfter(deadline: .now() + (find == nil ? 1.8 : 3.0)) {
                guard cid == celebrationID else { return }
                withAnimation(.easeInOut) { cheer = nil }
                showNext(after: 0.1)
            }
        }
    }

    /// A pill of paws from a place on the screen to the bar's paw.
    private func fly(from: CGRect?, amount: Int, for seconds: Double) {
        guard let from, let to = spots["paw"] else { return }
        let page = spots["page"]?.origin ?? .zero
        let f = PawFlyer(from: CGPoint(x: from.midX - page.x, y: from.midY - page.y),
                      to: CGPoint(x: to.midX - page.x, y: to.midY - page.y), amount: amount)
        flyers.append(f)
        DispatchQueue.main.async {
            withAnimation(.linear(duration: max(seconds, 0.01))) {      // its curves are in `PawFlight`
                if let i = flyers.firstIndex(where: { $0.id == f.id }) { flyers[i].landed = true }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds + 0.05) { flyers.removeAll { $0.id == f.id } }
    }

    /// "Undo" stays for six seconds after a tick.
    private func offerUndo(_ habit: Habit) {
        undoTurn += 1
        let turn = undoTurn
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { undoFor = habit }
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
            if turn == undoTurn { withAnimation(.easeOut(duration: 0.25)) { undoFor = nil } }
        }
    }

    func undo() {
        guard let habit = undoFor.flatMap({ h in store.habits.first { $0.id == h.id } }), store.isDone(habit, on: day) else { return undoFor = nil }
        kick(card: habit.id)
        if isToday { tick(habit) } else { tickYesterday(habit) }
    }

    /// Scrolled down, her jump can't be seen: she looks over the card that was ticked.
    private func peekOver(_ habit: Habit) {
        guard let mei = spots["mei"], mei.midY < Phone.top + 40 else { return }
        withAnimation(.spring(response: 0.36, dampingFraction: 0.66)) { peek = habit.id }
        let cid = celebrationID
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) {
            if cid == celebrationID { withAnimation(.easeIn(duration: 0.22)) { peek = nil } }
        }
    }

    private func tell(_ find: RoadFind) {
        Haptics.tap()
        withAnimation(.easeInOut(duration: 0.25)) { cheer = find.line }
        UIAccessibility.post(notification: .announcement, argument: find.line)
    }

    /// A find reached away from Home (a mood check-in, a focus round, a Lucky Paw card, the widget)
    /// is told a moment after Home can be seen again.
    func tellWaitingFind() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            guard store.freshFind != nil, !coverUp, !cheering, cheer == nil, isToday,
                  let find = store.takeFind() else { return }
            celebrationID += 1
            let cid = celebrationID
            tell(find)
            play([(.surprised, 1.2)])
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.6) {
                guard cid == celebrationID else { return }
                withAnimation(.easeInOut) { cheer = nil }
            }
        }
    }

    /// What Home still owes, one after the other, once nothing is open, playing or on its way: the day's three
    /// posted, a trip's arrival, a big streak day, a fresh start, the first goal. The store works out what is
    /// owed (2026-12-26), so a second quick tick, another screen or a closed app never loses one, a goal done
    /// in Sit with Mei or on the widget gets its moment too, and un-ticking takes it back.
    func showNext(after wait: Double = 1.2) {
        nextTurn += 1
        let turn = nextTurn
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) {
            guard turn == nextTurn, onHome, isToday, !coverUp, shortcut == nil, !showSouvenirs,
                  UIApplication.shared.applicationState == .active else { return }
            guard owesBig || extraDue else { return }
            guard !cheering, cheer == nil, store.freshFind == nil else { return showNext(after: 0.8) }
            if let next = HomeDebt.next(store) {
                pay(next)
            } else if !extraWaited {
                extraWaited = true                      // a breath after everything else
                showNext(after: 1.6)
            } else { showExtra() }
        }
    }

    private func pay(_ debt: HomeDebt) {
        switch debt {
        case .dayDone: postDay()
        case .arrival:
            if store.tripIndex <= Souvenir.all.count, !reduceMotion, !UIAccessibility.isVoiceOverRunning {
                store.arrivalWasShown()
                openJourney(arriving: true)         // Mei is seen getting there, then the gift
            } else { moment = tripMoment() }
        case .streak(let days): moment = .streak(days)
        case .freshStart: moment = .freshStart
        case .firstTick: moment = .firstHabit
        }
    }

    private var owesBig: Bool { HomeDebt.next(store) != nil }

    private func postDay() {
        guard let first = store.owedDayDone else { return }
        store.dayDoneWasShown()
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) { dayDone = DayDoneShow(habits: first) }
    }

    /// The week, the month's keepsake and Mei's gift of two days: one of them for each opening, and never
    /// before the day's first goal is done.
    private var extraDue: Bool { !hadExtra && HomeExtra.next(store) != nil }

    private func showExtra() {
        guard !hadExtra, let extra = HomeExtra.next(store) else { return }
        hadExtra = true
        switch extra {
        case .week(let due):
            store.markRecapSeen(due)
            recap = due
        case .keepsake(let month): keepsake = KeepsakeGift(id: month)
        case .taste: showTaste = true
        }
    }

    /// Mei Plus shows itself at most twice, ever, after a streak celebration (`PlusOffer`). If anything
    /// else has come up by then, it waits for another streak day.
    func offerPlus(streak: Int) {
        guard PlusOffer.isDue(streak: streak, store: store) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            guard isToday, !coverUp, shortcut == nil, !showSouvenirs, store.owedStreak() == nil,
                  UIApplication.shared.applicationState == .active else { return }
            PlusOffer.countOffer()
            showPlus = true
        }
    }

    /// Apple's own rating card (iOS shows it at most three times a year and may skip it).
    func askForRating() {
        guard !ratingAsked else { return }
        ratingAsked = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { requestReview() }
    }
}
