import Foundation

/// Mei's one-line answer after each quiz question (onboarding review, 2026-12-19: ten questions
/// with no reply felt like a survey). Shown in the question's bubble for about a second while
/// the clipboard cat writes. Plain words, never guilt; hard answers get the kindest lines.
enum MeiReply {
    static func line(question: String, answer: String) -> String {
        switch (question, answer) {
        case ("sleep", "lt6"): return "Noted. I'll keep evenings gentle."
        case ("sleep", "6to8"): return "Nice. That's a good base."
        case ("sleep", "8to10"): return "Love that. Rest matters."
        case ("sleep", "gt10"): return "Got it. Some days need more."
        case ("wakeup", "0to10"): return "Quick starter. Nice."
        case ("wakeup", "10to20"): return "Pretty normal. Got it."
        case ("wakeup", "20to30"), ("wakeup", "gt30"): return "Slow mornings are OK. We'll start small."
        case ("energy", "high"): return "Great. Let's use it well."
        case ("energy", "medium"): return "Then we'll go easy later in the day."
        case ("energy", "low"): return "Then we'll pick tiny things."
        case ("goal", "productive"): return "One thing at a time. That's how."
        case ("goal", "active"): return "Small moves count too."
        case ("goal", "consistent"): return "Little and often. I'll help."
        case ("goal", "calm"): return "Calm it is. No rush here."
        case ("goal", "unsure"): return "That's fine. We'll find out together."
        case ("support", "strong"): return "Lucky you. Now you have me too."
        case ("support", "some"): return "I'll be one more you can count on."
        case ("support", "few"): return "Then I'll be one of them."
        default: return "Got it."
        }
    }

    static func blockers(_ picked: Set<String>) -> String {
        if picked == ["nothing"] { return "Love that. Let's go." }
        if picked.contains("adhd") { return "Your brain isn't broken. We'll work with it." }
        if picked.contains("motivation") { return "Then we'll make it tiny." }
        if picked.contains("time") { return "Two minutes is enough here." }
        if picked.contains("plan") { return "I'll help you pick the first thing." }
        return "Got it. Thanks for telling me."
    }
}
