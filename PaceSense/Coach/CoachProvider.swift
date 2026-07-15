//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation


enum CoachProvider: String, CaseIterable, Identifiable, Sendable {
    case openAI
    case gemini
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .openAI: "OpenAI"
        case .gemini: "Gemini"
        }
    }
    
    var modelLabel: String {
        switch self {
        case .openAI: "GPT-4o"
        case .gemini: "Gemini 2.5 Flash"
        }
    }
    
    /// Stable model id for SpeziLLM / provider APIs.
    var modelID: String {
        switch self {
        case .openAI: "gpt-4o"
        case .gemini: "gemini-2.5-flash"
        }
    }
}


enum CoachInferenceFailureKind: Sendable {
    case missingOrInvalidKey
    case requestFailed(String)
}


struct CoachSuggestion: Identifiable, Hashable, Sendable {
    let id: String
    /// Chip label and the short text shown in chat.
    let title: String
    /// Full instruction sent to the model (not shown in chat).
    let backendPrompt: String
    
    
    init(id: String, title: String, backendPrompt: String? = nil) {
        self.id = id
        self.title = title
        self.backendPrompt = backendPrompt ?? title
    }
}


/// Encodes queued Coach prompts so the chat shows a friendly label while the model gets full context.
enum CoachPendingPromptCodec {
    private struct Payload: Codable {
        let display: String
        let backend: String
    }
    
    
    static func encode(display: String, backend: String? = nil) -> String {
        let payload = Payload(display: display, backend: backend ?? display)
        guard let data = try? JSONEncoder().encode(payload),
              let encoded = String(data: data, encoding: .utf8) else {
            return display
        }
        return "v2:\(encoded)"
    }
    
    
    static func decode(_ raw: String) -> (display: String, backend: String) {
        guard raw.hasPrefix("v2:"),
              let data = String(raw.dropFirst(3)).data(using: .utf8),
              let payload = try? JSONDecoder().decode(Payload.self, from: data) else {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            return (trimmed, trimmed)
        }
        return (payload.display, payload.backend)
    }
}


enum CoachPrompts {
    static let planMyDayBackend = """
        Using my live PaceSense check-in, step goal/ceiling, and PHONE CALENDAR busy times, \
        draft a practical hour-by-hour pacing plan for the rest of today. Work around existing \
        appointments. Include at least two rest windows and one gentle movement block that fits \
        my schedule. Keep the human reply short, then you MUST append a planEvents JSON block \
        (the app shows a calendar widget from this JSON — replies without JSON cannot be added to Plan).
        """
    
    static let blockWeekExerciseBackend = """
        Look at my PHONE CALENDAR for this week and my step goal/ceiling. Suggest specific \
        15–30 minute movement blocks I should add to my calendar on lighter days, and rest \
        protection on heavy days. Be concrete with times. Include planEvents JSON for any \
        blocks I should add.
        """
    
    static let morningBriefing = """
        Give me a 5-bullet morning pacing briefing from today’s check-in and step totals. \
        Mention budget risk, one Learn tip title to open, and one thing to avoid.
        """
    
    static let interpretWeek = """
        Interpret my recent check-ins and step pattern. Call out any overdoing risk and one \
        protective change for the next 48 hours. Stay within pacing only — no diagnosis.
        """
    
    static let deepenInsight = """
        Expand on my weekly insight card with practical pacing moves I can try today. \
        Keep it brief and non-clinical.
        """
    
    
    /// Contextual chips based on whether a check-in exists and how empty/full the chat is.
    static func suggestions(
        hasCheckIn: Bool,
        overBudget: Bool,
        messageCount: Int
    ) -> [CoachSuggestion] {
        if messageCount == 0 {
            return starterSuggestions(hasCheckIn: hasCheckIn, overBudget: overBudget)
        }
        if messageCount < 4 {
            return midChatSuggestions()
        }
        return lateChatSuggestions()
    }
    
    
    private static func starterSuggestions(hasCheckIn: Bool, overBudget: Bool) -> [CoachSuggestion] {
        var starter: [CoachSuggestion] = [
            .init(id: "briefing", title: "Morning briefing", backendPrompt: morningBriefing),
            .init(id: "plan", title: "Plan my day", backendPrompt: planMyDayBackend),
            .init(id: "weekblocks", title: "Block movement", backendPrompt: blockWeekExerciseBackend),
            .init(id: "pem", title: "Explain PEM", backendPrompt: "Explain PEM simply in pacing terms."),
            .init(
                id: "budget",
                title: "Am I over budget?",
                backendPrompt: "Am I over budget today based on my steps vs budget?"
            )
        ]
        if !hasCheckIn {
            starter.insert(
                .init(
                    id: "nocheckin",
                    title: "No check-in yet",
                    backendPrompt: """
                        I haven’t finished morning check-in. Give a safe default pacing plan until I check in.
                        """
                ),
                at: 0
            )
        }
        if overBudget {
            starter.insert(
                .init(
                    id: "over",
                    title: "I’m over budget",
                    backendPrompt: "I’m already over my step budget. Help me protect the rest of today without guilt."
                ),
                at: 0
            )
        }
        return starter
    }
    
    
    private static func midChatSuggestions() -> [CoachSuggestion] {
        [
            .init(
                id: "rest",
                title: "Rest micro-break",
                backendPrompt: "Suggest a rest micro-break for the next 15 minutes."
            ),
            .init(
                id: "tomorrow",
                title: "Change tomorrow",
                backendPrompt: "What should I change tomorrow based on today?"
            ),
            .init(id: "week", title: "Interpret week", backendPrompt: interpretWeek),
            .init(
                id: "learn",
                title: "Point me to Learn",
                backendPrompt: "Name one Learn card I should open next and why."
            )
        ]
    }
    
    
    private static func lateChatSuggestions() -> [CoachSuggestion] {
        [
            .init(
                id: "shorter",
                title: "Make that shorter",
                backendPrompt: "Make your last answer shorter and more actionable."
            ),
            .init(
                id: "evening",
                title: "Evening wind-down",
                backendPrompt: "Help me wind down tonight without another boom–bust."
            ),
            .init(id: "insight", title: "Deepen insight", backendPrompt: deepenInsight),
            .init(
                id: "clarify",
                title: "Clarify last tip",
                backendPrompt: "Clarify the most important tip from your last reply with one concrete example."
            )
        ]
    }
}
