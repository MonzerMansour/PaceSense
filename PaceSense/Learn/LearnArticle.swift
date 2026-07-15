//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation


struct LearnArticle: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let tag: String
    let markdown: String
    let sourceLine: String
    let readingMinutes: Int
    
    
    static let allTags: [String] = [
        "Basics", "Practice", "Rest", "Sleep", "Triggers", "Privacy", "Safety", "Tools"
    ]
    
    
    static let catalog: [LearnArticle] = [
        LearnArticle(
            id: "what-is-pacing",
            title: "What is pacing / PEM?",
            tag: "Basics",
            markdown: """
            # What is pacing / PEM?

            **Pacing** means staying inside a sustainable energy envelope so you can do what matters without repeated crashes.

            **Post-exertional malaise (PEM)** is a delayed worsening of symptoms \
            after physical, cognitive, or emotional effort — often hours to a day later.

            PaceSense uses check-ins and step budgets as **self-management structure**,
            not a diagnosis tool.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 2
        ),
        LearnArticle(
            id: "energy-budget",
            title: "How to use an energy budget",
            tag: "Practice",
            markdown: """
            # How to use an energy budget

            1. Complete the morning check-in (including sleep hours).
            2. Review today’s suggested step budget on **Today**.
            3. Treat the budget as a soft ceiling — rest windows count.
            4. If yesterday crashed you, prefer a rest or light plan.

            Budgets come from simple transparent rules, not machine learning.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 2
        ),
        LearnArticle(
            id: "rest-windows",
            title: "Building rest windows into the day",
            tag: "Rest",
            markdown: """
            # Building rest windows into the day

            A rest window is intentional recovery — not “lazy time.” Try:

            - Schedule 10–20 minutes of quiet after any demanding block
            - Stop *before* you hit empty (leave 20–30% in the tank)
            - Pair rest with low-sensory cues: dim light, fewer screens, horizontal rest if helpful

            PaceSense Plan includes a daily rest-window reminder so recovery is on the calendar, not an afterthought.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 3
        ),
        LearnArticle(
            id: "sleep-and-budget",
            title: "Sleep hours and today’s budget",
            tag: "Sleep",
            markdown: """
            # Sleep hours and today’s budget

            Morning check-in now asks **how many hours** you slept (slider), not only a vague quality label.

            Rule of thumb used by PaceSense:

            - Under 5 hours → suggest a tighter step budget
            - 5–6.5 hours → mild reduction
            - About 6.5–8.5 hours → neutral
            - Longer sleep ≠ automatic green light if energy or PEM say otherwise

            Sleep is one input among energy, PEM, and planned intensity.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 2
        ),
        LearnArticle(
            id: "boom-bust",
            title: "Spotting boom–bust cycles",
            tag: "Triggers",
            markdown: """
            # Spotting boom–bust cycles

            A common trap: feeling better → doing “everything” → delayed crash → forced rest → repeat.

            Protective moves:

            - Cap extras after a good night
            - Spread tasks across days
            - Use Coach → “What should I change tomorrow?” after a high-step day

            Weekly insight on Today looks for high-step days followed by low next-day energy.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 3
        ),
        LearnArticle(
            id: "cognitive-load",
            title: "Cognitive and social energy count",
            tag: "Triggers",
            markdown: """
            # Cognitive and social energy count

            Steps are only one demand. Meetings, screens, crowded places, and emotional stress \
            can drain the same daily envelope.

            When energy is low:

            - Prefer one hard cognitive task, not a stack
            - Shorten calls
            - Trade social plans for quieter connection when needed

            Tell Coach if today is cognitively heavy so pacing advice accounts for more than steps.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 2
        ),
        LearnArticle(
            id: "micro-breaks",
            title: "Micro-breaks that actually help",
            tag: "Practice",
            markdown: """
            # Micro-breaks that actually help

            Tiny recoveries prevent big crashes:

            - 3–5 minutes eyes closed / body supported
            - Stretching without “working out”
            - Hydration + snack before the next task block
            - One song of quiet, then return

            Ask Coach for a rest micro-break script sized to your remaining step budget.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 2
        ),
        LearnArticle(
            id: "weekly-review",
            title: "Getting value from weekly review",
            tag: "Practice",
            markdown: """
            Weekly review asks what helped and what cost you. Use it to:

            1. Name 1–2 patterns (not a perfect diary)

            2. Pick one protective change for next week

            3. Ask Coach to interpret the week with your check-in history

            Consistency beats perfection — three check-ins still teach more than none.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 2
        ),
        LearnArticle(
            id: "using-coach",
            title: "Using Pace Coach safely",
            tag: "Tools",
            markdown: """
            # Using Pace Coach safely

            Coach can run on **OpenAI** or **Google Gemini** after you paste your own API key \
            into the Keychain (never hardcoded in the app).

            Good uses:

            - Plan a light afternoon
            - Morning briefing from today’s numbers
            - Explain a Learn card in simpler words

            Coach refuses diagnosis and medication advice by design. Keys stay on device.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 2
        ),
        LearnArticle(
            id: "healthkit-use",
            title: "How PaceSense uses HealthKit",
            tag: "Privacy",
            markdown: """
            # How PaceSense uses HealthKit

            PaceSense reads **step count** and **heart rate** to show live progress against your budget and a simple weekly trend.

            Data stays on device unless you enable cloud sync (Firebase is off by default for demos).

            You can revoke Health access any time in iOS Settings.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 2
        ),
        LearnArticle(
            id: "when-to-clinician",
            title: "When to talk to a clinician",
            tag: "Safety",
            markdown: """
            # When to talk to a clinician

            Contact a clinician or emergency services for:

            - Chest pain, trouble breathing, fainting, or neurological sudden change
            - Severe or rapidly worsening symptoms
            - Questions about medications, diagnoses, or treatment plans

            PaceSense and the in-app Coach **do not** replace clinical care.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 1
        ),
        LearnArticle(
            id: "start-gentle",
            title: "First week: start gentle",
            tag: "Basics",
            markdown: """
            # First week: start gentle

            Day 1–2: complete check-ins and notice the budget (don’t chase it).

            Day 3–4: add one protected rest window.

            Day 5–7: compare step days with next-day energy; ask Coach to interpret the week.

            If everything feels like too much, choose **Rest** intensity and revisit Learn → Rest windows.
            """,
            sourceLine: "Stanford Spezi education stub — replace with clinician-reviewed copy",
            readingMinutes: 2
        )
    ]
    
    
    static var titlesForCoach: [String] {
        catalog.map(\.title)
    }
    
    
    static func articles(tag: String?) -> [LearnArticle] {
        guard let tag, tag != "All" else {
            return catalog
        }
        return catalog.filter { $0.tag == tag }
    }
}
