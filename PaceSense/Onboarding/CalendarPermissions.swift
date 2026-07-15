//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziOnboarding
import SpeziViews
import SwiftUI


struct CalendarPermissions: View {
    @Environment(EventKitCalendarStore.self) private var calendarStore
    @Environment(ManagedNavigationStack.Path.self) private var managedNavigationPath
    
    @State private var processing = false
    
    
    var body: some View {
        OnboardingView(
            content: {
                VStack {
                    OnboardingTitleView(
                        title: "Calendar Access",
                        subtitle: "Sync your real schedule and export PaceSense plans to a separate phone calendar."
                    )
                    Spacer()
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 150))
                        .foregroundColor(.accentColor)
                        .accessibilityHidden(true)
                    Text(
                        "PaceSense reads your existing calendar to plan around busy times, "
                        + "and can add plan events to a dedicated PaceSense calendar on your phone."
                    )
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 16)
                    Spacer()
                }
            },
            footer: {
                OnboardingActionsView(
                    "Grant Access",
                    action: {
                        processing = true
                        _ = await calendarStore.requestAccess()
                        calendarStore.syncEnabled = true
                        processing = false
                        managedNavigationPath.nextStep()
                    }
                )
            }
        )
        .navigationBarBackButtonHidden(processing)
        .navigationTitle(Text(verbatim: ""))
        .toolbar(.visible)
    }
}


#Preview {
    ManagedNavigationStack {
        CalendarPermissions()
    }
    .previewWith(standard: PaceSenseStandard()) {
        EventKitCalendarStore()
    }
}
