//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziScheduler
import SwiftUI


struct PlanDayContainer: View {
    let day: Date
    let doseSlots: [DoseSlot]
    let planOccurrences: [PlanOccurrence]
    let phoneCalendarEvents: [CalendarEventSummary]
    let onOpenSpeziEvent: (Event) -> Void
    let onEditPlanEvent: (PlanOccurrence) -> Void
    let onReschedulePlanEvent: (PlanOccurrence, Date) -> Void
    let onDeletePlanEvent: (UUID) -> Void
    let onMarkTaken: (DoseSlot) -> Void
    
    @EventQuery private var events: [Event]
    
    
    var body: some View {
        PlanDayTimelineView(
            day: day,
            speziEvents: events.filter { !$0.completed },
            doseSlots: doseSlots,
            planOccurrences: planOccurrences,
            phoneCalendarEvents: phoneCalendarEvents,
            onOpenSpeziEvent: onOpenSpeziEvent,
            onEditPlanEvent: onEditPlanEvent,
            onReschedulePlanEvent: onReschedulePlanEvent,
            onDeletePlanEvent: onDeletePlanEvent,
            onMarkTaken: onMarkTaken
        )
    }
    
    
    init(
        day: Date,
        doseSlots: [DoseSlot],
        planOccurrences: [PlanOccurrence],
        phoneCalendarEvents: [CalendarEventSummary],
        onOpenSpeziEvent: @escaping (Event) -> Void,
        onEditPlanEvent: @escaping (PlanOccurrence) -> Void,
        onReschedulePlanEvent: @escaping (PlanOccurrence, Date) -> Void,
        onDeletePlanEvent: @escaping (UUID) -> Void,
        onMarkTaken: @escaping (DoseSlot) -> Void
    ) {
        self.day = day
        self.doseSlots = doseSlots
        self.planOccurrences = planOccurrences
        self.phoneCalendarEvents = phoneCalendarEvents
        self.onOpenSpeziEvent = onOpenSpeziEvent
        self.onEditPlanEvent = onEditPlanEvent
        self.onReschedulePlanEvent = onReschedulePlanEvent
        self.onDeletePlanEvent = onDeletePlanEvent
        self.onMarkTaken = onMarkTaken
        let start = Calendar.current.startOfDay(for: day)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        self._events = EventQuery(in: start..<end)
    }
}
