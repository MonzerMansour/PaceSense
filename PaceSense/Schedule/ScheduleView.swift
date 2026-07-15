//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

@_spi(TestingSupport) import SpeziAccount
import SpeziHealthKit
import SpeziScheduler
import SwiftUI


/// Plan tab entry point (keeps historical `ScheduleView` name for previews / references).
struct ScheduleView: View {
    @Binding private var presentingAccount: Bool
    
    
    var body: some View {
        PlanView(presentingAccount: $presentingAccount)
    }
    
    
    init(presentingAccount: Binding<Bool>) {
        self._presentingAccount = presentingAccount
    }
}


#Preview {
    @Previewable @State var presentingAccount = false
    
    ScheduleView(presentingAccount: $presentingAccount)
        .previewWith(standard: PaceSenseStandard()) {
            PaceSenseScheduler()
            Scheduler()
            CheckInStore()
            MedicationStore()
            PlanEventStore()
            AccountConfiguration(service: InMemoryAccountService())
            HealthKit {
                CollectSamples(.stepCount)
            }
        }
}
