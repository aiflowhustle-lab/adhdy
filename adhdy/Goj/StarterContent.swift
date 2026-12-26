import Foundation

/// What a fresh install begins with.
extension HabitStore {
    static var starterHabits: [Habit] {
        [
            Habit(title: "Drink a glass of water", duration: "1 min", icon: "icon-water", tileHex: 0xDDF2FD, time: .morning),
            Habit(title: "Stretch like a cat", duration: "2 min", icon: "icon-stretch", tileHex: 0xEEE8FC, time: .morning),
            Habit(title: "Open the curtains", duration: "10 sec", icon: "icon-curtains", tileHex: 0xFFF2D2, time: .morning),
            Habit(title: "Take my meds", duration: "10 sec", icon: "icon-pills", tileHex: 0xE0F7EE, time: .morning),
            Habit(title: "Walk to the mailbox", duration: "5 min", icon: "icon-sneaker", tileHex: 0xFFE7E1, time: .afternoon),
            Habit(title: "Reply to one text", duration: "1 min", icon: "icon-phone", tileHex: 0xE3E6FB, time: .afternoon),
            Habit(title: "Brain dump for 2 min", duration: "2 min", icon: "icon-notebook", tileHex: 0xEEE8FC, time: .evening),
        ]
    }

    static let starterFunMenu: [ListItem] = [
        "Dance to one song", "Doodle for 5 minutes", "Make a fancy drink",
        "Step outside and look at the sky", "Build something tiny", "Text a friend a meme",
    ].map { ListItem(text: $0) }

    static let starterWindDown: [ListItem] = [
        "Dim the lights", "Put my phone on the charger", "Write tomorrow's one thing",
        "Wash my face", "Stretch like a cat",
    ].map { ListItem(text: $0) }
}
