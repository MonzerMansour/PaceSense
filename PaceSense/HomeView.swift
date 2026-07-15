//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

@_spi(TestingSupport) import SpeziAccount
import SwiftUI


struct HomeView: View {
    enum Tabs: String {
        case today
        case plan
        case meds
        case learn
        case coach
    }
    
    
    @AppStorage(StorageKeys.homeTabSelection) private var selectedTab = Tabs.today
    @AppStorage(StorageKeys.tabViewCustomization) private var tabViewCustomization = TabViewCustomization()
    
    @Environment(AlertCenterStore.self) private var alertCenter
    
    @State private var presentingAccount = false
    @State private var presentingUrgentAlert = false
    
    
    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Dashboard", systemImage: "bolt.heart", value: .today) {
                DashboardView(presentingAccount: $presentingAccount)
            }.customizationID("home.today")
            Tab("Plan", systemImage: "list.clipboard", value: .plan) {
                ScheduleView(presentingAccount: $presentingAccount)
            }.customizationID("home.plan")
            Tab("Learn", systemImage: "book", value: .learn) {
                LearnView(presentingAccount: $presentingAccount)
            }.customizationID("home.learn")
            Tab("Coach", systemImage: "bubble.left.and.bubble.right", value: .coach) {
                CoachView(presentingAccount: $presentingAccount)
            }.customizationID("home.coach")
        }
        .tabViewStyle(.automatic)
        .tabViewCustomization($tabViewCustomization)
        .onAppear {
            // Former Meds tab is merged into Plan.
            if selectedTab == .meds {
                selectedTab = .plan
            }
        }
        .sheet(isPresented: $presentingAccount) {
            AccountSheet(dismissAfterSignIn: false)
        }
        .accountRequired(!FeatureFlags.disableFirebase && !FeatureFlags.skipOnboarding) {
            AccountSheet()
        }
        .onAppear { presentingUrgentAlert = alertCenter.pendingUrgentAlert != nil }
        .onChange(of: alertCenter.pendingUrgentAlert?.id) { _, _ in
            presentingUrgentAlert = alertCenter.pendingUrgentAlert != nil
        }
        .sheet(isPresented: $presentingUrgentAlert) {
            if let urgent = alertCenter.pendingUrgentAlert {
                UrgentAlertSheet(alert: urgent)
            }
        }
    }
}


#Preview {
    var details = AccountDetails()
    details.userId = "lelandstanford@stanford.edu"
    details.name = PersonNameComponents(givenName: "Leland", familyName: "Stanford")
    
    return HomeView()
        .previewWith(standard: PaceSenseStandard()) {
            AlertCenterStore()
            PaceSenseScheduler()
            CheckInStore()
            CareContactStore()
            CoachConversationStore()
            MedicationStore()
            PlanEventStore()
            AccountConfiguration(service: InMemoryAccountService(), activeDetails: details)
        }
}
