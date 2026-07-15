//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziLLM


extension LLMContext {
    var lastAssistantMessageText: String? {
        for entity in reversed() {
            if case .assistant(let tools) = entity.role,
               tools.isEmpty,
               entity.complete,
               !entity.content.isEmpty {
                return entity.content
            }
        }
        return nil
    }
    
    
    mutating func sanitizeLastAssistantMessageForDisplay() {
        guard let index = lastIndex(where: { entity in
            if case .assistant(let tools) = entity.role {
                return tools.isEmpty && entity.complete && !entity.content.isEmpty
            }
            return false
        }) else {
            return
        }
        
        let entity = self[index]
        let sanitized = CoachPlanParser.sanitizeForDisplay(entity.content)
        guard sanitized != entity.content else { return }
        
        self[index] = LLMContextEntity(
            role: entity.role,
            content: sanitized,
            complete: entity.complete,
            id: entity.id,
            date: entity.date
        )
    }
}
