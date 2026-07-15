//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

@_spi(TestingSupport) import SpeziAccount
import SpeziHealthKit
import SpeziHealthKitUI
import SpeziKeychainStorage
import SpeziLLM
import SpeziLLMGemini
import SpeziLLMOpenAI
import SpeziViews
import SwiftUI


struct CoachView: View {
    @Environment(Account.self) private var account: Account?
    @Environment(CheckInStore.self) private var checkInStore
    @Environment(KeychainStorage.self) private var keychainStorage
    @Environment(CoachConversationStore.self) private var coachStore
    @Environment(MedicationStore.self) private var medicationStore
    @Environment(PlanEventStore.self) private var planStore
    @Environment(EventKitCalendarStore.self) private var calendarStore
    
    @HealthKitStatisticsQuery(.stepCount, aggregatedBy: [.sum], over: .day, timeRange: .today)
    private var todaysStepStats
    
    @HealthKitCharacteristicQuery(.dateOfBirth)
    private var dateOfBirth
    
    @HealthKitQuery(.bodyMass, timeRange: .currentYear, limit: 1)
    private var bodyMassSamples
    
    @HealthKitQuery(.height, timeRange: .currentYear, limit: 1)
    private var heightSamples
    
    @Binding private var presentingAccount: Bool
    
    @AppStorage(StorageKeys.coachProvider) private var providerRaw = CoachProvider.openAI.rawValue
    @AppStorage(StorageKeys.coachPendingPrompt) private var pendingPromptStorage = ""
    @AppStorage(StorageKeys.homeTabSelection) private var selectedTab = HomeView.Tabs.coach.rawValue
    
    @State private var presentingAPIKeySheet = false
    @State private var pendingPrompt: (display: String, backend: String)?
    @State private var didAutoPromptForKey = false
    @State private var statusBanner: String?
    @State private var pendingPlanProposal: CoachPlanProposal?
    
    
    private var preferredProvider: CoachProvider {
        get { CoachProvider(rawValue: providerRaw) ?? .openAI }
        nonmutating set { providerRaw = newValue.rawValue }
    }
    
    private var stepsToday: Int {
        Int(todaysStepStats.first?.sumQuantity()?.doubleValue(for: .count()) ?? 0)
    }
    
    private var stepBudget: Int {
        PacingBudget.suggestedSteps(checkIn: checkInStore.budgetSourceCheckIn)
    }
    
    private var stepGoal: Int {
        PacingBudget.suggestedStepGoal(checkIn: checkInStore.budgetSourceCheckIn)
    }
    
    private var checkInSummary: String {
        var summary = checkInStore.coachContextSummary(
            stepsToday: stepsToday,
            stepGoal: stepGoal,
            stepBudget: stepBudget
        )
        if let meds = medicationStore.coachSummaryLine() {
            summary += "\n\(meds)"
        }
        if let plan = planStore.coachSummaryLine() {
            summary += "\n\(plan)"
        }
        if let phoneDay = calendarStore.coachDaySummary() {
            summary += "\n\(phoneDay)"
        }
        if let phoneWeek = calendarStore.coachWeekSummary() {
            summary += "\n\(phoneWeek)"
        }
        return summary
    }
    
    private var healthProfileLine: String? {
        HealthProfileFormatting.summaryLine(
            dateOfBirth: dateOfBirth,
            bodyMass: bodyMassSamples.last,
            height: heightSamples.last
        )
    }
    
    private var chatMessageCount: Int {
        switch coachStore.activeProvider {
        case .openAI:
            coachStore.openAISession?.context.chat.filter { $0.role == .user || $0.role == .assistant }.count ?? 0
        case .gemini:
            coachStore.geminiSession?.context.chat.filter { $0.role == .user || $0.role == .assistant }.count ?? 0
        case .none:
            0
        }
    }
    
    private var suggestions: [CoachSuggestion] {
        CoachPrompts.suggestions(
            hasCheckIn: checkInStore.todaysCheckIn != nil,
            overBudget: stepsToday > stepBudget,
            messageCount: chatMessageCount
        )
    }
    
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let statusBanner {
                    CoachStatusBanner(text: statusBanner) { self.statusBanner = nil }
                }
                chatArea
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        coachBottomChrome
                    }
            }
            .navigationTitle("Coach")
            .toolbar { coachToolbar }
            .sheet(isPresented: $presentingAPIKeySheet, content: apiKeySheet)
            .task {
                consumeStoredPendingPrompt()
                await prepareSession(autoOpenKeysIfMissing: true)
            }
            .onAppear {
                scanForPlanProposal()
                calendarStore.refreshAuthorizationState()
            }
        }
    }
    
    
    @ViewBuilder private var coachBottomChrome: some View {
        VStack(spacing: 0) {
                if let pendingPlanProposal {
                    CoachPlanCalendarWidget(
                        proposal: pendingPlanProposal,
                        onAdd: { selectedIDs, syncPhone in
                            Task { await importProposal(pendingPlanProposal, selectedIDs: selectedIDs, syncPhone: syncPhone) }
                        },
                        onDismiss: { self.pendingPlanProposal = nil }
                    )
                .padding(.bottom, 4)
            }
            if coachStore.activeProvider != nil {
                CoachSuggestionStrip(suggestions: suggestions) { suggestion in
                    Task { await sendSuggestion(suggestion) }
                }
            }
            footer
        }
        .background(.bar)
    }
    
    
    @ViewBuilder private var chatArea: some View {
        CoachChatArea(
            coachStore: coachStore,
            hasResolvedKey: CoachSessionFactory.resolvedProvider(in: keychainStorage, preferred: preferredProvider) != nil,
            onBeforeGenerate: refreshLiveData,
            onAfterGenerate: {
                scanForPlanProposal()
                coachStore.sanitizeLastAssistantMessageForDisplay()
                coachStore.persistTranscriptFromActiveSession()
            },
            onMissingOrInvalidKey: { presentingAPIKeySheet = true },
            onRequestFailed: { statusBanner = $0 },
            onOpenAPIKeys: { presentingAPIKeySheet = true }
        )
    }
    
    
    private var footer: some View {
        VStack(spacing: 4) {
            if let provider = coachStore.activeProvider {
                Text("Using \(provider.title) (\(provider.modelLabel)) · chat is saved across tabs")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text(CoachSessionFactory.safetyFooter)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }
    
    
    @ToolbarContentBuilder private var coachToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("API Keys") { presentingAPIKeySheet = true }
        }
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Button("Clear chat", role: .destructive) {
                    coachStore.clearConversation()
                    Task {
                        await prepareSession(autoOpenKeysIfMissing: false)
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
        if account != nil {
            ToolbarItem(placement: .topBarTrailing) {
                AccountButton(isPresented: $presentingAccount)
            }
        }
    }
    
    
    init(presentingAccount: Binding<Bool>) {
        self._presentingAccount = presentingAccount
    }
    
    
    private func refreshLiveData() {
        coachStore.refreshLiveDataBeforeGenerate(
            checkInSummary: checkInSummary,
            healthProfileLine: healthProfileLine
        )
    }
    
    
    private func apiKeySheet() -> some View {
        CoachAPIKeySheet(
            preferredProvider: Binding(get: { preferredProvider }, set: { preferredProvider = $0 }),
            onSaved: { provider in
                preferredProvider = provider
                presentingAPIKeySheet = false
                statusBanner = nil
                await prepareSession(autoOpenKeysIfMissing: false)
            },
            onClose: { presentingAPIKeySheet = false }
        )
    }
    
    
    private func consumeStoredPendingPrompt() {
        let trimmed = pendingPromptStorage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        pendingPrompt = CoachPendingPromptCodec.decode(trimmed)
        pendingPromptStorage = ""
    }
    
    
    @MainActor
    private func prepareSession(autoOpenKeysIfMissing: Bool) async {
        guard CoachSessionFactory.resolvedProvider(in: keychainStorage, preferred: preferredProvider) != nil else {
            if autoOpenKeysIfMissing && !didAutoPromptForKey {
                didAutoPromptForKey = true
                presentingAPIKeySheet = true
            }
            return
        }
        
        coachStore.ensureSession(
            preferred: preferredProvider,
            checkInSummary: checkInSummary,
            healthProfileLine: healthProfileLine
        )
        
        if let pendingPrompt {
            let queued = pendingPrompt
            self.pendingPrompt = nil
            if !queued.display.isEmpty {
                await sendQueuedPrompt(display: queued.display, backend: queued.backend)
            }
        }
    }
}


extension CoachView {
    @MainActor
    func scanForPlanProposal() {
        pendingPlanProposal = CoachPlanImporter.scanProposal(from: coachStore)
    }
    
    
    @MainActor
    func importProposal(
        _ proposal: CoachPlanProposal,
        selectedIDs: Set<String>,
        syncPhone: Bool
    ) async {
        let result = await CoachPlanImporter.importProposal(
            proposal,
            selectedIDs: selectedIDs,
            planStore: planStore,
            calendarStore: calendarStore,
            syncPhone: syncPhone
        )
        pendingPlanProposal = nil
        
        guard result.planCount > 0 else { return }
        
        if result.phoneSyncRequested {
            if !result.phoneAccessGranted {
                statusBanner = """
                    Added \(result.planCount) event\(result.planCount == 1 ? "" : "s") to Plan. \
                    Allow calendar access to sync to your phone (Plan tab → calendar icon).
                    """
            } else if result.phoneSyncCount < result.planCount {
                statusBanner = """
                    Added \(result.planCount) to Plan. Synced \(result.phoneSyncCount) to the PaceSense phone calendar \
                    (check the PaceSense calendar in the Calendar app).
                    """
                selectedTab = HomeView.Tabs.plan.rawValue
            } else {
                statusBanner = """
                    Added \(result.planCount) to Plan and your PaceSense phone calendar. \
                    Open the Plan tab or Calendar app → PaceSense calendar to see them.
                    """
                selectedTab = HomeView.Tabs.plan.rawValue
            }
        } else {
            statusBanner = "Added \(result.planCount) event\(result.planCount == 1 ? "" : "s") to Plan."
            selectedTab = HomeView.Tabs.plan.rawValue
        }
    }
    
    
    @MainActor
    func sendSuggestion(_ suggestion: CoachSuggestion) async {
        await sendQueuedPrompt(display: suggestion.title, backend: suggestion.backendPrompt)
    }
    
    
    @MainActor
    func sendQueuedPrompt(display: String, backend: String) async {
        statusBanner = nil
        coachStore.queueChipBackendPrompt(backend)
        switch coachStore.activeProvider {
        case .openAI:
            coachStore.openAISession?.context.append(userInput: display)
        case .gemini:
            coachStore.geminiSession?.context.append(userInput: display)
        case .none:
            pendingPrompt = (display, backend)
            pendingPromptStorage = CoachPendingPromptCodec.encode(display: display, backend: backend)
            presentingAPIKeySheet = true
        }
    }
}


#Preview {
    CoachView(presentingAccount: .constant(false))
        .previewWith(standard: PaceSenseStandard()) {
            CheckInStore()
            CoachConversationStore()
            MedicationStore()
            PlanEventStore()
            EventKitCalendarStore()
            KeychainStorage()
            LLMRunner {
                LLMOpenAIPlatform(configuration: .init(authToken: .keychain(for: LLMOpenAIPlatform.self)))
                LLMGeminiPlatform(configuration: .init(authToken: .keychain(for: LLMGeminiPlatform.self)))
            }
            HealthKit {
                CollectSamples(.stepCount)
                CollectSamples(.bodyMass)
                CollectSamples(.height)
                RequestReadAccess(characteristic: [HealthKitCharacteristic.dateOfBirth])
            }
            AccountConfiguration(service: InMemoryAccountService())
        }
}
