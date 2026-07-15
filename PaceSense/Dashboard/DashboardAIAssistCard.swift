//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct DashboardAIAssistCard: View {
    let weeklyInsightText: String
    let onOpenCoach: (_ display: String, _ backend: String) -> Void
    
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("AI pacing assists", systemImage: "sparkles").font(.headline)
            Text("Opens Coach with your saved OpenAI or Gemini key.")
                .font(.caption)
                .foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                assistButton("Plan my day", systemImage: "calendar", backend: CoachPrompts.planMyDayBackend)
                assistButton("Morning briefing", systemImage: "sun.horizon", backend: CoachPrompts.morningBriefing)
                assistButton("Interpret week", systemImage: "chart.line.uptrend.xyaxis", backend: CoachPrompts.interpretWeek)
                assistButton(
                    "Deepen insight",
                    systemImage: "lightbulb.fill",
                    backend: CoachPrompts.deepenInsight + "\n\nInsight: \(weeklyInsightText)"
                )
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
    
    
    private func assistButton(_ title: String, systemImage: String, backend: String) -> some View {
        Button {
            onOpenCoach(title, backend)
        } label: {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
    }
}
