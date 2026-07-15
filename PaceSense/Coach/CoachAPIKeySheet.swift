//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziKeychainStorage
import SwiftUI


/// Compact provider + key entry (avoids the tall Spezi onboarding layout).
struct CoachAPIKeySheet: View {
    @Environment(KeychainStorage.self) private var keychainStorage
    
    @Binding var preferredProvider: CoachProvider
    let onSaved: (CoachProvider) async -> Void
    let onClose: () -> Void
    
    @State private var apiKey = ""
    @State private var statusMessage: String?
    @State private var saving = false
    
    
    var body: some View {
        NavigationStack {
            formContent
                .padding()
                .navigationTitle("API Keys")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", action: onClose)
                    }
                }
        }
        .presentationDetents([.height(260), .medium])
        .presentationDragIndicator(.visible)
        .onChange(of: preferredProvider) { _, _ in
            apiKey = ""
            statusMessage = existingKeyHint
        }
        .onAppear { statusMessage = existingKeyHint }
    }
    
    
    private var formContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("Provider", selection: $preferredProvider) {
                ForEach(CoachProvider.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)
            
            SecureField("Paste \(preferredProvider.title) API key", text: $apiKey)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
            
            if let statusMessage {
                Text(statusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Button {
                Task { await save() }
            } label: {
                Group {
                    if saving {
                        ProgressView()
                    } else {
                        Text("Save \(preferredProvider.title) key")
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || saving)
            
            Spacer(minLength: 0)
        }
    }
    
    
    private var existingKeyHint: String? {
        if CoachSessionFactory.hasAPIKey(for: preferredProvider, in: keychainStorage) {
            return "A \(preferredProvider.title) key is already saved — paste a new one to replace it."
        }
        return "Keys stay in Keychain on this device."
    }
    
    
    @MainActor
    private func save() async {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        saving = true
        defer { saving = false }
        
        do {
            switch preferredProvider {
            case .openAI:
                try keychainStorage.store(
                    Credentials(username: "OpenAI_Token", password: trimmed),
                    for: .openAIKey
                )
            case .gemini:
                try keychainStorage.store(
                    Credentials(username: "Gemini_Token", password: trimmed),
                    for: .geminiKey
                )
            }
            apiKey = ""
            await onSaved(preferredProvider)
        } catch {
            statusMessage = "Couldn’t save key. Try again."
        }
    }
}
