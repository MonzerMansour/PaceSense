//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziKeychainStorage
import SpeziLLM
import SpeziLLMGemini
import SpeziLLMOpenAI


enum CoachSessionFactory {
    static let safetyFooter = """
        PaceSense Coach discusses pacing only. It does not diagnose, prescribe, \
        or replace emergency care. If you are in danger, call local emergency services.
        """
    
    
    static func resolvedProvider(in keychain: KeychainStorage, preferred: CoachProvider) -> CoachProvider? {
        if hasAPIKey(for: preferred, in: keychain) {
            return preferred
        }
        if hasAPIKey(for: .openAI, in: keychain) {
            return .openAI
        }
        if hasAPIKey(for: .gemini, in: keychain) {
            return .gemini
        }
        return nil
    }
    
    
    static func hasAPIKey(for provider: CoachProvider, in keychain: KeychainStorage) -> Bool {
        switch provider {
        case .openAI:
            return (try? keychain.retrieveCredentials(withUsername: "OpenAI_Token", for: .openAIKey)) != nil
        case .gemini:
            return (try? keychain.retrieveCredentials(withUsername: "Gemini_Token", for: .geminiKey)) != nil
        }
    }
    
    
    static func combinedSystemPrompt(
        provider: CoachProvider,
        checkInSummary: String,
        healthProfileLine: String?
    ) -> String {
        var blocks = [
            """
            You are Pace Coach inside the PaceSense app. You only discuss pacing, energy budgeting, \
            PEM awareness, rest planning, and how to interpret the user’s in-app check-in and step totals.

            Hard rules:
            - Do not diagnose conditions, interpret labs, or recommend medications or dosages.
            - Do not provide emergency medical instructions beyond urging emergency care when appropriate.
            - If asked for diagnosis or meds, refuse briefly and redirect to a clinician. \
            Point to Learn → When to talk to a clinician when relevant.
            - Stay encouraging, concrete, and brief.
            - Treat injected LIVE PACESENSE NUMBERS as the only source of truth for today’s steps, budget, and check-in.
            - Never ask the user what their steps or budget are — those values are already provided in context.
            - Prefer actionable pacing plans with rest windows over vague encouragement.
            - You may mention PaceSense medicine reminder times from LIVE data, but never recommend doses, changes, or interactions.
            - When the user asks to plan a day or week, read PHONE CALENDAR context in LIVE data and schedule around existing commitments.
            - When proposing schedulable blocks, append a machine-readable JSON block after your human reply:
              ```json
              {"planEvents":[{"title":"Gentle walk","kind":"exercise","startHour":10,"startMinute":0,\
              "durationMinutes":15,"exerciseType":"walk","notes":"optional"}]}
              ```
              Use kind: exercise, appointment, or custom. Use 24h startHour/startMinute. Include 1-6 realistic blocks only.
            """,
            """
            Live PaceSense context (provider: \(provider.title) / \(provider.modelLabel)):
            \(checkInSummary)
            Learn library titles: \(LearnArticle.titlesForCoach.joined(separator: ", ")).
            When helpful, say “See Learn → <title>”.
            """
        ]
        if let healthProfileLine, !healthProfileLine.isEmpty {
            blocks.append(
                "Health profile (user-shared via Apple Health; use only for gentle pacing context, never diagnosis): \(healthProfileLine)."
            )
        }
        return blocks.joined(separator: "\n\n")
    }
    
    
    @MainActor
    static func makeOpenAISession(
        runner: LLMRunner,
        provider: CoachProvider,
        checkInSummary: String,
        healthProfileLine: String?
    ) -> LLMOpenAISession {
        let schema = LLMOpenAISchema(
            parameters: .init(
                modelType: .gpt4o,
                systemPrompt: combinedSystemPrompt(
                    provider: provider,
                    checkInSummary: checkInSummary,
                    healthProfileLine: healthProfileLine
                )
            )
        )
        return runner(with: schema)
    }
    
    
    @MainActor
    static func makeGeminiSession(
        runner: LLMRunner,
        provider: CoachProvider,
        checkInSummary: String,
        healthProfileLine: String?
    ) -> LLMGeminiSession {
        let schema = LLMGeminiSchema(
            parameters: .init(
                modelType: .gemini2_5_flash,
                systemPrompt: combinedSystemPrompt(
                    provider: provider,
                    checkInSummary: checkInSummary,
                    healthProfileLine: healthProfileLine
                )
            )
        )
        return runner(with: schema)
    }
    
    
    static func classifyFailure(_ error: Error) -> CoachInferenceFailureKind {
        let text = String(describing: error).lowercased()
        if text.contains("invalidapitoken")
            || text.contains("invalid api token")
            || text.contains("unauthorized")
            || text.contains("401") {
            return .missingOrInvalidKey
        }
        return .requestFailed(String(describing: error))
    }
}
