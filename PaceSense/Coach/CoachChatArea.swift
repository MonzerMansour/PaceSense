//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziLLM
import SpeziLLMGemini
import SpeziLLMOpenAI
import SpeziViews
import SwiftUI


struct CoachChatArea: View {
    let coachStore: CoachConversationStore
    let hasResolvedKey: Bool
    let onBeforeGenerate: () -> Void
    let onAfterGenerate: () -> Void
    let onMissingOrInvalidKey: () -> Void
    let onRequestFailed: (String) -> Void
    let onOpenAPIKeys: () -> Void
    
    
    var body: some View {
        if coachStore.activeProvider == .openAI, let session = coachStore.openAISession {
            PaceCoachChatView(
                session: sessionBinding(session),
                onBeforeGenerate: onBeforeGenerate,
                onAfterGenerate: onAfterGenerate,
                onMissingOrInvalidKey: onMissingOrInvalidKey,
                onRequestFailed: onRequestFailed
            )
        } else if coachStore.activeProvider == .gemini, let session = coachStore.geminiSession {
            PaceCoachChatView(
                session: sessionBinding(session),
                onBeforeGenerate: onBeforeGenerate,
                onAfterGenerate: onAfterGenerate,
                onMissingOrInvalidKey: onMissingOrInvalidKey,
                onRequestFailed: onRequestFailed
            )
        } else if hasResolvedKey {
            ProgressView("Starting coach…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ContentUnavailableView {
                Label("Add an API key", systemImage: "key.fill")
            } description: {
                Text("Use API Keys (top left) to add OpenAI or Gemini. Chat stays greyed out until a key is saved.")
                    .foregroundStyle(.secondary)
            } actions: {
                Button("Add API Key", action: onOpenAPIKeys)
                    .buttonStyle(.borderedProminent)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground).opacity(0.7))
        }
    }
    
    
    private func sessionBinding<Session: LLMSession>(_ session: Session) -> Binding<Session> {
        Binding(get: { session }, set: { _ in })
    }
}
