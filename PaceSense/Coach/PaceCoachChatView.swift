//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziChat
import SpeziLLM
import SpeziLLMOpenAI
import SwiftUI


/// Chat UI that refuses empty generates, and only surfaces key problems to the API sheet.
struct PaceCoachChatView<Session: LLMSession>: View {
    @Binding private var llm: Session
    private let onBeforeGenerate: () -> Void
    private let onAfterGenerate: () -> Void
    private let onMissingOrInvalidKey: () -> Void
    private let onRequestFailed: (String) -> Void
    
    @State private var messageTaskIdentifier: Int?
    
    @MainActor private var inputDisabled: Bool {
        llm.state.representation == .processing
    }
    
    
    var body: some View {
        ChatView(
            $llm.context.chat,
            disableInput: inputDisabled,
            exportFormat: nil,
            messagePendingAnimation: .automatic
        )
        .onChange(of: llm.context) { oldValue, newValue in
            guard oldValue.count != newValue.count,
                  let last = newValue.last,
                  last.role == .user,
                  last.complete,
                  !last.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return
            }
            messageTaskIdentifier = (messageTaskIdentifier ?? 0) + 1
        }
        .task(id: messageTaskIdentifier) {
            guard messageTaskIdentifier != nil else { return }
            await runGeneration()
        }
    }
    
    
    init(
        session: Binding<Session>,
        onBeforeGenerate: @escaping () -> Void,
        onAfterGenerate: @escaping () -> Void,
        onMissingOrInvalidKey: @escaping () -> Void,
        onRequestFailed: @escaping (String) -> Void
    ) {
        self._llm = session
        self.onBeforeGenerate = onBeforeGenerate
        self.onAfterGenerate = onAfterGenerate
        self.onMissingOrInvalidKey = onMissingOrInvalidKey
        self.onRequestFailed = onRequestFailed
    }
    
    
    @MainActor
    private func runGeneration() async {
        let hasUser = llm.context.contains { entity in
            if case .user = entity.role {
                return !entity.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
            return false
        }
        guard hasUser else {
            return
        }
        
        onBeforeGenerate()
        
        do {
            let stream = try await llm.generate()
            for try await token in stream {
                llm.context.append(assistantOutput: token)
            }
            llm.context.completeAssistantStreaming()
            onAfterGenerate()
        } catch is CancellationError {
            // noop
        } catch {
            llm.state = .ready
            switch CoachSessionFactory.classifyFailure(error) {
            case .missingOrInvalidKey:
                onMissingOrInvalidKey()
            case .requestFailed(let message):
                onRequestFailed(friendlyMessage(for: message))
            }
        }
    }
    
    
    private func friendlyMessage(for raw: String) -> String {
        let lower = raw.lowercased()
        if lower.contains("invalidrequest") || lower.contains("invalid_argument") || lower.contains("contents") {
            return "Coach couldn’t send that message. Try a suggestion chip or rephrase — your API key is still saved."
        }
        if lower.contains("not found") || lower.contains("no longer available") || lower.contains("model") {
            return "The model wasn’t available. Pull to refresh Coach or switch provider in API Keys."
        }
        if lower.contains("quota") || lower.contains("429") {
            return "Rate limit or quota hit. Wait a moment, then try again."
        }
        return "Coach hit a temporary error. Your key is still saved — try again in a moment."
    }
}
