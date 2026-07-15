//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziOnboarding
import SpeziViews
import SwiftUI


struct InterestingModules: View {
    @Environment(ManagedNavigationStack.Path.self) private var managedNavigationPath
    
    
    var body: some View {
        SequentialOnboardingView(
            title: "How PaceSense helps",
            subtitle: "Structure for days with limited energy — not a substitute for clinical care.",
            steps: [
                SequentialOnboardingView.Step(
                    title: "Today",
                    description: "Your energy bank shows steps versus budget, heart-rate glance, and a weekly insight card."
                ),
                SequentialOnboardingView.Step(
                    title: "Plan",
                    description: "Morning check-in, afternoon rest window, and a weekly pacing review live on your schedule."
                ),
                SequentialOnboardingView.Step(
                    title: "Learn",
                    description: "Short curated cards on pacing, PEM, HealthKit use, and when to contact a clinician."
                ),
                SequentialOnboardingView.Step(
                    title: "Coach",
                    description: "An AI coach locked to pacing encouragement using your recent numbers — refuses diagnosis and meds."
                )
            ],
            actionText: "Next",
            action: {
                managedNavigationPath.nextStep()
            }
        )
    }
}


#Preview {
    ManagedNavigationStack {
        InterestingModules()
    }
}
