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
    let title: String
    let prompt: String
}


enum CoachPrompts {
    static let planMyDay = """
        Using my live PaceSense check-in and step budget, draft a gentle hour-by-hour pacing plan \
        for the rest of today. Include at least two rest windows. Keep it short and concrete.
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
            var starter: [CoachSuggestion] = [
                .init(id: "briefing", title: "Morning briefing", prompt: morningBriefing),
                .init(id: "plan", title: "Plan my day", prompt: planMyDay),
                .init(id: "pem", title: "Explain PEM", prompt: "Explain PEM simply in pacing terms."),
                .init(id: "budget", title: "Am I over budget?", prompt: "Am I over budget today based on my steps vs budget?")
            ]
            if !hasCheckIn {
                starter.insert(
                    .init(
                        id: "nocheckin",
                        title: "No check-in yet",
                        prompt: "I haven’t finished morning check-in. Give a safe default pacing plan until I check in."
                    ),
                    at: 0
                )
            }
            if overBudget {
                starter.insert(
                    .init(
                        id: "over",
                        title: "I’m over budget",
                        prompt: "I’m already over my step budget. Help me protect the rest of today without guilt."
                    ),
                    at: 0
                )
            }
            return starter
        }
        
        if messageCount < 4 {
            return [
                .init(id: "rest", title: "Rest micro-break", prompt: "Suggest a rest micro-break for the next 15 minutes."),
                .init(id: "tomorrow", title: "Change tomorrow", prompt: "What should I change tomorrow based on today?"),
                .init(id: "week", title: "Interpret week", prompt: interpretWeek),
                .init(id: "learn", title: "Point me to Learn", prompt: "Name one Learn card I should open next and why.")
            ]
        }
        
        return [
            .init(id: "shorter", title: "Make that shorter", prompt: "Make your last answer shorter and more actionable."),
            .init(id: "evening", title: "Evening wind-down", prompt: "Help me wind down tonight without another boom–bust."),
            .init(id: "insight", title: "Deepen insight", prompt: deepenInsight),
            .init(
                id: "clarify",
                title: "Clarify last tip",
                prompt: "Clarify the most important tip from your last reply with one concrete example."
            )
        ]
    }
}
