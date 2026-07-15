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
    
    @State private var presentingAPIKeySheet = false
    @State private var pendingPrompt: String?
    @State private var didAutoPromptForKey = false
    @State private var statusBanner: String?
    
    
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
                if coachStore.activeProvider != nil {
                    CoachSuggestionStrip(suggestions: suggestions) { prompt in
                        Task { await sendSuggestion(prompt) }
                    }
                }
                footer
            }
            .navigationTitle("Coach")
            .toolbar { coachToolbar }
            .sheet(isPresented: $presentingAPIKeySheet, content: apiKeySheet)
            .task {
                consumeStoredPendingPrompt()
                await prepareSession(autoOpenKeysIfMissing: true)
            }
        }
    }
    
    
    @ViewBuilder private var chatArea: some View {
        if coachStore.activeProvider == .openAI, let session = coachStore.openAISession {
            PaceCoachChatView(
                session: sessionBinding(session),
                onBeforeGenerate: refreshLiveData,
                onAfterGenerate: { coachStore.persistTranscriptFromActiveSession() },
                onMissingOrInvalidKey: { presentingAPIKeySheet = true },
                onRequestFailed: { statusBanner = $0 }
            )
        } else if coachStore.activeProvider == .gemini, let session = coachStore.geminiSession {
            PaceCoachChatView(
                session: sessionBinding(session),
                onBeforeGenerate: refreshLiveData,
                onAfterGenerate: { coachStore.persistTranscriptFromActiveSession() },
                onMissingOrInvalidKey: { presentingAPIKeySheet = true },
                onRequestFailed: { statusBanner = $0 }
            )
        } else if CoachSessionFactory.resolvedProvider(in: keychainStorage, preferred: preferredProvider) != nil {
            ProgressView("Starting coach…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            missingKeyState
        }
    }
    
    
    private var missingKeyState: some View {
        ContentUnavailableView {
            Label("Add an API key", systemImage: "key.fill")
        } description: {
            Text("Use API Keys (top left) to add OpenAI or Gemini. Chat stays greyed out until a key is saved.")
                .foregroundStyle(.secondary)
        } actions: {
            Button("Add API Key") { presentingAPIKeySheet = true }
                .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground).opacity(0.7))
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
    
    
    private func sessionBinding<Session: LLMSession>(_ session: Session) -> Binding<Session> {
        Binding(get: { session }, set: { _ in })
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
        pendingPrompt = trimmed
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
            let trimmed = pendingPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
            self.pendingPrompt = nil
            if !trimmed.isEmpty {
                await sendSuggestion(trimmed)
            }
        }
    }
    
    
    @MainActor
    private func sendSuggestion(_ prompt: String) async {
        statusBanner = nil
        refreshLiveData()
        switch coachStore.activeProvider {
        case .openAI:
            coachStore.openAISession?.context.append(userInput: prompt)
        case .gemini:
            coachStore.geminiSession?.context.append(userInput: prompt)
        case .none:
            pendingPrompt = prompt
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
