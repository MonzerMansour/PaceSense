//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation


enum PlanTimelineSnap {
    static let timelineStartHour = 6
    static let timelineEndHour = 22
    
    
    /// Snap a dragged start time to 15-minute increments within the visible day grid.
    static func snappedStart(
        from occurrenceStart: Date,
        dragMinutes: Int,
        calendar: Calendar = .current
    ) -> Date {
        let stepped = occurrenceStart.addingTimeInterval(TimeInterval(dragMinutes * 60))
        let minute = calendar.component(.minute, from: stepped)
        let roundedMinute = (minute / 15) * 15
        let hour = calendar.component(.hour, from: stepped)
        let day = calendar.startOfDay(for: stepped)
        var candidate = calendar.date(bySettingHour: hour, minute: roundedMinute, second: 0, of: day) ?? stepped
        
        let minHour = timelineStartHour
        let maxHour = timelineEndHour
        if calendar.component(.hour, from: candidate) < minHour {
            candidate = calendar.date(bySettingHour: minHour, minute: 0, second: 0, of: day) ?? candidate
        }
        if calendar.component(.hour, from: candidate) >= maxHour {
            candidate = calendar.date(bySettingHour: maxHour - 1, minute: 45, second: 0, of: day) ?? candidate
        }
        return candidate
    }
    
    
    static func dragMinutes(translationY: CGFloat, hourHeight: CGFloat) -> Int {
        Int((translationY / hourHeight * 60).rounded())
    }
}
