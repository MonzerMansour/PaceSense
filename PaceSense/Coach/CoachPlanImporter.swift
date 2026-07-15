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


struct CoachPlanImportResult: Sendable {
    let planCount: Int
    let phoneSyncCount: Int
    let phoneSyncRequested: Bool
    let phoneAccessGranted: Bool
}


enum CoachPlanImporter {
    @MainActor
    static func lastAssistantText(from coachStore: CoachConversationStore) -> String? {
        switch coachStore.activeProvider {
        case .openAI:
            return coachStore.openAISession?.context.lastAssistantMessageText
        case .gemini:
            return coachStore.geminiSession?.context.lastAssistantMessageText
        case .none:
            return nil
        }
    }
    
    
    @MainActor
    static func scanProposal(from coachStore: CoachConversationStore) -> CoachPlanProposal? {
        guard let text = lastAssistantText(from: coachStore) else { return nil }
        guard let proposal = CoachPlanParser.parse(from: text), !proposal.planEvents.isEmpty else {
            return nil
        }
        return proposal
    }
    
    
    @MainActor
    static func importProposal(
        _ proposal: CoachPlanProposal,
        selectedIDs: Set<String>? = nil,
        planStore: PlanEventStore,
        calendarStore: EventKitCalendarStore,
        syncPhone: Bool
    ) async -> CoachPlanImportResult {
        let events = CoachPlanParser.planEvents(from: proposal, selectedIDs: selectedIDs, on: .now)
        planStore.upsertBatch(events)
        
        guard syncPhone, !events.isEmpty else {
            return CoachPlanImportResult(
                planCount: events.count,
                phoneSyncCount: 0,
                phoneSyncRequested: false,
                phoneAccessGranted: calendarStore.authorizationGranted
            )
        }
        
        calendarStore.syncEnabled = true
        let granted = await calendarStore.ensureAccessForExport()
        guard granted else {
            return CoachPlanImportResult(
                planCount: events.count,
                phoneSyncCount: 0,
                phoneSyncRequested: true,
                phoneAccessGranted: false
            )
        }
        
        var synced = 0
        for event in events {
            do {
                if let identifier = try await calendarStore.syncToPhoneCalendar(event, force: true) {
                    planStore.updateEventKitIdentifier(event.id, identifier: identifier)
                    synced += 1
                }
            } catch {
                continue
            }
        }
        
        return CoachPlanImportResult(
            planCount: events.count,
            phoneSyncCount: synced,
            phoneSyncRequested: true,
            phoneAccessGranted: true
        )
    }
}
