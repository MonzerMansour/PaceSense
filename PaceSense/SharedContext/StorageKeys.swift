//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//


/// Constants shared across the Spezi Teamplate Application to access storage information including the `AppStorage` and `SceneStorage`
enum StorageKeys {
    // MARK: - Onboarding
    /// A `Bool` flag indicating of the onboarding was completed.
    static let onboardingFlowComplete = "onboardingFlow.complete"
    
    // MARK: - Home
    /// The currently selected home tab.
    static let homeTabSelection = "home.tabselection"
    /// The TabView customization on iPadOS
    static let tabViewCustomization = "home.tab-view-customization"
    
    // MARK: - Plan
    /// Plan calendar mode: `day` or `week`.
    static let planDisplayMode = "plan.displayMode"
    /// Focused calendar day key `yyyy-MM-dd` for Plan (empty = today).
    static let planFocusDayKey = "plan.focusDayKey"
    
    // MARK: - Calendar sync
    /// Export PaceSense plan events to a dedicated phone calendar.
    static let calendarSyncEnabled = "calendar.syncEnabled"
    /// Cached EventKit calendar identifier for PaceSense export calendar.
    static let paceSenseCalendarIdentifier = "calendar.paceSenseCalendarID"
    
    // MARK: - Coach
    /// Preferred LLM provider for Pace Coach (`openai` or `gemini`).
    static let coachProvider = "coach.provider"
    /// Optional prompt queued when jumping to Coach from Today / Learn.
    static let coachPendingPrompt = "coach.pendingPrompt"
}
