//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation


struct ProposedPlanEvent: Identifiable, Codable, Hashable, Sendable {
    var id: String { "\(title)-\(startHour)-\(startMinute)" }
    let title: String
    let kind: String
    let startHour: Int
    let startMinute: Int
    let durationMinutes: Int
    let exerciseType: String?
    let notes: String?
}


struct CoachPlanProposal: Codable, Sendable {
    let planEvents: [ProposedPlanEvent]
    
    
    var sortedEvents: [ProposedPlanEvent] {
        planEvents.sorted {
            if $0.startHour != $1.startHour {
                return $0.startHour < $1.startHour
            }
            return $0.startMinute < $1.startMinute
        }
    }
}


extension ProposedPlanEvent {
    var planKind: PlanEvent.Kind {
        PlanEvent.Kind(coachKind: kind)
    }
    
    
    var startMinutesFromMidnight: Int {
        startHour * 60 + startMinute
    }
    
    
    var endMinutesFromMidnight: Int {
        startMinutesFromMidnight + durationMinutes
    }
    
    
    func formattedStartTime(calendar: Calendar = .current) -> String {
        guard let date = calendar.date(
            bySettingHour: startHour,
            minute: startMinute,
            second: 0,
            of: .now
        ) else {
            return String(format: "%d:%02d", startHour, startMinute)
        }
        return date.formatted(date: .omitted, time: .shortened)
    }
    
    
    func formattedEndTime(calendar: Calendar = .current) -> String {
        let total = endMinutesFromMidnight
        let hour = (total / 60) % 24
        let minute = total % 60
        guard let date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: .now) else {
            return String(format: "%d:%02d", hour, minute)
        }
        return date.formatted(date: .omitted, time: .shortened)
    }
    
    
    var kindLabel: String {
        switch kind.lowercased() {
        case "movement": "Movement"
        case "rest": "Rest"
        case "exercise": "Exercise"
        case "appointment": "Appointment"
        default: planKind.label
        }
    }
}


enum CoachPlanParser {
    static func parse(from text: String) -> CoachPlanProposal? {
        if let fenced = extractFencedJSON(from: text),
           let proposal = decode(fenced),
           !proposal.planEvents.isEmpty {
            return proposal
        }
        if let trailing = extractTrailingJSONObject(from: text),
           let proposal = decode(trailing),
           !proposal.planEvents.isEmpty {
            return proposal
        }
        let narrative = parseNarrativeBlocks(from: text)
        if !narrative.isEmpty {
            return CoachPlanProposal(planEvents: narrative)
        }
        return nil
    }
    
    
    static func planEvents(
        from proposal: CoachPlanProposal,
        selectedIDs: Set<String>? = nil,
        on day: Date,
        calendar: Calendar = .current
    ) -> [PlanEvent] {
        let filteredEvents = if let selectedIDs {
            proposal.planEvents.filter { selectedIDs.contains($0.id) }
        } else {
            proposal.planEvents
        }
        let dayStart = calendar.startOfDay(for: day)
        return filteredEvents.compactMap { proposed in
            guard let stamped = calendar.date(
                bySettingHour: proposed.startHour,
                minute: proposed.startMinute,
                second: 0,
                of: dayStart
            ) else {
                return nil
            }
            let kind = PlanEvent.Kind(coachKind: proposed.kind)
            let exercise = proposed.exerciseType.flatMap { PlanEvent.ExerciseType(rawValue: $0) }
            return PlanEvent(
                title: proposed.title,
                kind: kind,
                exerciseType: kind == .exercise ? (exercise ?? .walk) : nil,
                start: stamped,
                durationMinutes: max(5, proposed.durationMinutes),
                recurrence: .none,
                notes: proposed.notes ?? "Added from Coach"
            )
        }
    }
    
    
    private static func decode(_ json: String) -> CoachPlanProposal? {
        guard let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(CoachPlanProposal.self, from: data)
    }
    
    
    private static func extractFencedJSON(from text: String) -> String? {
        let pattern = #"```json\s*([\s\S]*?)\s*```"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[range])
    }
    
    
    private static func extractTrailingJSONObject(from text: String) -> String? {
        guard let start = text.lastIndex(of: "{"),
              let end = text.lastIndex(of: "}") else {
            return nil
        }
        let snippet = String(text[start...end])
        guard snippet.contains("planEvents") else { return nil }
        return snippet
    }
    
    
    static func sanitizeForDisplay(_ text: String) -> String {
        var result = text
        
        if let regex = try? NSRegularExpression(pattern: #"```(?:json)?\s*[\s\S]*?```"#) {
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: "")
        }
        
        if let inlineStart = result.range(
            of: #"(?:^|\n)\s*json\s*\{"#,
            options: [.regularExpression, .caseInsensitive]
        ) {
            result = String(result[..<inlineStart.lowerBound])
        } else if let trailing = extractTrailingJSONObject(from: result),
                  let range = result.range(of: trailing) {
            result.removeSubrange(range)
        }
        
        while result.contains("\n\n\n") {
            result = result.replacingOccurrences(of: "\n\n\n", with: "\n\n")
        }
        
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    
    private static func parseNarrativeBlocks(from text: String) -> [ProposedPlanEvent] {
        var events: [ProposedPlanEvent] = []
        var seen = Set<String>()
        
        let patterns = [
            #"(?i)([A-Za-z][A-Za-z0-9'& /-]{1,40}?)\s+at\s+(\d{1,2}):(\d{2})\s*(AM|PM)"#,
            #"(?i)(\d{1,2}):(\d{2})\s*(AM|PM)\s*[-–:]\s*([A-Za-z][A-Za-z0-9'& /-]{1,40})"#
        ]
        
        for pattern in patterns {
            appendNarrativeMatches(from: text, pattern: pattern, titleFirst: pattern.contains("at"), into: &events, seen: &seen)
        }
        
        return events.sorted {
            if $0.startHour != $1.startHour {
                return $0.startHour < $1.startHour
            }
            return $0.startMinute < $1.startMinute
        }
    }
    
    
    private static func appendNarrativeMatches(
        from text: String,
        pattern: String,
        titleFirst: Bool,
        into events: inout [ProposedPlanEvent],
        seen: inout Set<String>
    ) {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
        let range = NSRange(text.startIndex..., in: text)
        regex.enumerateMatches(in: text, range: range) { match, _, _ in
            guard let match,
                  let event = narrativeEvent(from: match, in: text, titleFirst: titleFirst) else {
                return
            }
            let key = "\(event.title)-\(event.startHour)-\(event.startMinute)"
            guard !seen.contains(key) else { return }
            seen.insert(key)
            events.append(event)
        }
    }
    
    
    private static func narrativeEvent(
        from match: NSTextCheckingResult,
        in text: String,
        titleFirst: Bool
    ) -> ProposedPlanEvent? {
        guard match.numberOfRanges >= 5 else { return nil }
        
        let title: String
        let hour: Int
        let minute: Int
        
        if titleFirst {
            guard let titleRange = Range(match.range(at: 1), in: text),
                  let hourRange = Range(match.range(at: 2), in: text),
                  let minuteRange = Range(match.range(at: 3), in: text),
                  let meridiemRange = Range(match.range(at: 4), in: text),
                  let parsed = parseClock(
                    hour: Int(text[hourRange]) ?? 0,
                    minute: Int(text[minuteRange]) ?? 0,
                    meridiem: String(text[meridiemRange])
                  ) else {
                return nil
            }
            title = cleanNarrativeTitle(String(text[titleRange]))
            hour = parsed.hour
            minute = parsed.minute
        } else {
            guard let hourRange = Range(match.range(at: 1), in: text),
                  let minuteRange = Range(match.range(at: 2), in: text),
                  let meridiemRange = Range(match.range(at: 3), in: text),
                  let titleRange = Range(match.range(at: 4), in: text),
                  let parsed = parseClock(
                    hour: Int(text[hourRange]) ?? 0,
                    minute: Int(text[minuteRange]) ?? 0,
                    meridiem: String(text[meridiemRange])
                  ) else {
                return nil
            }
            title = cleanNarrativeTitle(String(text[titleRange]))
            hour = parsed.hour
            minute = parsed.minute
        }
        
        guard !title.isEmpty else { return nil }
        let kind = inferKind(from: title)
        return ProposedPlanEvent(
            title: title,
            kind: kind,
            startHour: hour,
            startMinute: minute,
            durationMinutes: defaultDuration(title: title, kind: kind),
            exerciseType: inferExerciseType(from: title),
            notes: "Suggested by Coach"
        )
    }
    
    
    private static func cleanNarrativeTitle(_ raw: String) -> String {
        var title = raw
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: #"^[-*•\s]+"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        let leadingNoise = #"(?i)^(and\s+)?(your|a|an|the|second)\s+"#
        while let range = title.range(of: leadingNoise, options: .regularExpression) {
            title.removeSubrange(range)
        }
        return title.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    
    private static func parseClock(hour: Int, minute: Int, meridiem: String) -> (hour: Int, minute: Int)? {
        guard (1...12).contains(hour), (0...59).contains(minute) else { return nil }
        let upper = meridiem.uppercased()
        var hour24 = hour % 12
        if upper == "PM" {
            hour24 += 12
        }
        return (hour24, minute)
    }
    
    
    private static func inferKind(from title: String) -> String {
        let lower = title.lowercased()
        if lower.contains("rest") || lower.contains("wind down") || lower.contains("break") {
            return "rest"
        }
        if lower.contains("walk") || lower.contains("movement") || lower.contains("stretch") || lower.contains("exercise") {
            return "exercise"
        }
        if lower.contains("checkup") || lower.contains("appointment") || lower.contains("meeting") {
            return "appointment"
        }
        return "custom"
    }
    
    
    private static func inferExerciseType(from title: String) -> String? {
        let lower = title.lowercased()
        if lower.contains("walk") {
            return "walk"
        }
        if lower.contains("stretch") {
            return "stretch"
        }
        if lower.contains("yoga") {
            return "yoga"
        }
        return nil
    }
    
    
    private static func defaultDuration(title: String, kind: String) -> Int {
        let lower = title.lowercased()
        if kind == "rest" {
            return 30
        }
        if lower.contains("walk") || lower.contains("movement") {
            return 20
        }
        if kind == "appointment" {
            return 60
        }
        return 30
    }
}
