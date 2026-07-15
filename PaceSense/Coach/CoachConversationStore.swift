//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import Observation
import Spezi
import SpeziKeychainStorage
import SpeziLLM
import SpeziLLMGemini
import SpeziLLMOpenAI


/// Owns Coach LLM sessions + persists transcript so chat survives tab switches and relaunches.
@Observable
final class CoachConversationStore: Module, DefaultInitializable, EnvironmentAccessible {
    private static let transcriptKey = "pacesense.coach.transcript"
    private static let liveDataMarker = "[PACESENSE_LIVE_DATA]"
    
    
    struct PersistedMessage: Codable, Sendable {
        enum Role: String, Codable, Sendable {
            case user
            case assistant
        }
        
        let role: Role
        let content: String
    }
    
    
    @ObservationIgnored @Dependency(LLMRunner.self) private var runner
    @ObservationIgnored @Dependency(KeychainStorage.self) private var keychainStorage
    
    @MainActor private(set) var openAISession: LLMOpenAISession?
    @MainActor private(set) var geminiSession: LLMGeminiSession?
    @MainActor private(set) var activeProvider: CoachProvider?
    
    
    init() {}
    
    
    @MainActor
    func ensureSession(
        preferred: CoachProvider,
        checkInSummary: String,
        healthProfileLine: String?
    ) {
        guard let provider = CoachSessionFactory.resolvedProvider(in: keychainStorage, preferred: preferred) else {
            openAISession = nil
            geminiSession = nil
            activeProvider = nil
            return
        }
        
        if activeProvider == provider {
            if provider == .openAI, let session = openAISession {
                refreshLiveData(on: session, snapshot: checkInSummary, healthProfileLine: healthProfileLine)
                return
            }
            if provider == .gemini, let session = geminiSession {
                refreshLiveData(on: session, snapshot: checkInSummary, healthProfileLine: healthProfileLine)
                return
            }
        }
        
        openAISession = nil
        geminiSession = nil
        activeProvider = provider
        createSession(provider: provider, checkInSummary: checkInSummary, healthProfileLine: healthProfileLine)
    }
    
    
    @MainActor
    func refreshLiveDataBeforeGenerate(checkInSummary: String, healthProfileLine: String?) {
        if let session = openAISession, activeProvider == .openAI {
            refreshLiveData(on: session, snapshot: checkInSummary, healthProfileLine: healthProfileLine)
        } else if let session = geminiSession, activeProvider == .gemini {
            refreshLiveData(on: session, snapshot: checkInSummary, healthProfileLine: healthProfileLine)
        }
    }
    
    
    @MainActor
    func persistTranscriptFromActiveSession() {
        let context: LLMContext
        switch activeProvider {
        case .openAI: context = openAISession?.context ?? []
        case .gemini: context = geminiSession?.context ?? []
        case .none: return
        }
        guard let data = try? JSONEncoder().encode(transcript(from: context)) else {
            return
        }
        UserDefaults.standard.set(data, forKey: Self.transcriptKey)
    }
    
    
    @MainActor
    func clearConversation() {
        openAISession = nil
        geminiSession = nil
        activeProvider = nil
        UserDefaults.standard.removeObject(forKey: Self.transcriptKey)
    }
    
    
    @MainActor
    private func createSession(
        provider: CoachProvider,
        checkInSummary: String,
        healthProfileLine: String?
    ) {
        switch provider {
        case .openAI:
            let session = CoachSessionFactory.makeOpenAISession(
                runner: runner,
                provider: provider,
                checkInSummary: checkInSummary,
                healthProfileLine: healthProfileLine
            )
            seedContext(on: session, checkInSummary: checkInSummary, healthProfileLine: healthProfileLine, provider: provider)
            openAISession = session
        case .gemini:
            let session = CoachSessionFactory.makeGeminiSession(
                runner: runner,
                provider: provider,
                checkInSummary: checkInSummary,
                healthProfileLine: healthProfileLine
            )
            seedContext(on: session, checkInSummary: checkInSummary, healthProfileLine: healthProfileLine, provider: provider)
            geminiSession = session
        }
    }
    
    
    @MainActor
    private func seedContext(
        on session: some LLMSession,
        checkInSummary: String,
        healthProfileLine: String?,
        provider: CoachProvider
    ) {
        let base = CoachSessionFactory.combinedSystemPrompt(
            provider: provider,
            checkInSummary: checkInSummary,
            healthProfileLine: healthProfileLine
        )
        session.context.append(systemMessage: base, insertAtStart: true)
        refreshLiveData(on: session, snapshot: checkInSummary, healthProfileLine: healthProfileLine)
        
        for message in loadTranscript() {
            switch message.role {
            case .user:
                session.context.append(userInput: message.content)
            case .assistant:
                session.context.append(assistantOutput: message.content, complete: true)
            }
        }
    }
    
    
    @MainActor
    private func refreshLiveData(
        on session: some LLMSession,
        snapshot: String,
        healthProfileLine: String?
    ) {
        session.context.removeAll {
            if case .system = $0.role {
                return $0.content.contains(Self.liveDataMarker)
            }
            return false
        }
        
        var body = """
            \(Self.liveDataMarker)
            LIVE PACESENSE NUMBERS — authoritative source of truth. \
            Never ask the user for today’s steps, step budget, check-in answers, or Health profile values. Use these:
            
            \(snapshot)
            """
        if let healthProfileLine, !healthProfileLine.isEmpty {
            body += "\nHealth profile: \(healthProfileLine)"
        }
        session.context.append(systemMessage: body, insertAtStart: true)
    }
    
    
    private func transcript(from context: LLMContext) -> [PersistedMessage] {
        context.compactMap { entity in
            switch entity.role {
            case .user:
                return PersistedMessage(role: .user, content: entity.content)
            case .assistant(let tools) where tools.isEmpty && entity.complete && !entity.content.isEmpty:
                return PersistedMessage(role: .assistant, content: entity.content)
            default:
                return nil
            }
        }
    }
    
    
    private func loadTranscript() -> [PersistedMessage] {
        guard let data = UserDefaults.standard.data(forKey: Self.transcriptKey),
              let decoded = try? JSONDecoder().decode([PersistedMessage].self, from: data) else {
            return []
        }
        return Array(decoded.suffix(40))
    }
}
