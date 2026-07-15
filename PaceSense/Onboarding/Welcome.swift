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


struct Welcome: View {
    @Environment(ManagedNavigationStack.Path.self) private var managedNavigationPath
    
    
    var body: some View {
        OnboardingView(
            title: "PaceSense",
            subtitle: """
                Daily pacing support for limited energy — check-ins, a step budget, \
                trusted Learn cards, and a Coach that only talks about pacing.
                """,
            areas: [
                OnboardingInformationView.Area(
                    icon: {
                        Image(systemName: "bolt.heart.fill")
                            .accessibilityHidden(true)
                    },
                    title: "Energy check-ins",
                    description: "Log morning energy, sleep, PEM risk, and today’s planned intensity."
                ),
                OnboardingInformationView.Area(
                    icon: {
                        Image(systemName: "figure.walk")
                            .accessibilityHidden(true)
                    },
                    title: "Step budget",
                    description: "See live steps versus a simple rule-based budget built from your check-in."
                ),
                OnboardingInformationView.Area(
                    icon: {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .accessibilityHidden(true)
                    },
                    title: "Pace Coach",
                    description: "Ask pacing questions with your recent check-in and activity as context — never diagnosis."
                )
            ],
            actionText: "Continue",
            action: {
                managedNavigationPath.nextStep()
            }
        )
        .padding(.top, 24)
    }
}


#Preview {
    ManagedNavigationStack {
        Welcome()
    }
}
