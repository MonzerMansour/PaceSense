//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import class FirebaseFirestore.FirestoreSettings
import class FirebaseFirestore.MemoryCacheSettings
import Spezi
import SpeziAccount
import SpeziFirebaseAccount
import SpeziFirebaseAccountStorage
import SpeziFirebaseStorage
import SpeziFirestore
import SpeziHealthKit
import SpeziKeychainStorage
import SpeziLLM
import SpeziLLMGemini
import SpeziLLMOpenAI
import SpeziNotifications
import SpeziOnboarding
import SpeziScheduler
import SwiftUI


class PaceSenseDelegate: SpeziAppDelegate {
    override var configuration: Configuration {
        Configuration(standard: PaceSenseStandard()) {
            if !FeatureFlags.disableFirebase {
                AccountConfiguration(
                    service: FirebaseAccountService(providers: [.emailAndPassword, .signInWithApple], emulatorSettings: accountEmulator),
                    storageProvider: FirestoreAccountStorage(storeIn: FirebaseConfiguration.userCollection),
                    configuration: [
                        .requires(\.userId),
                        .requires(\.name),
                        .collects(\.genderIdentity),
                        .collects(\.dateOfBirth)
                    ]
                )
                
                firestore
                if FeatureFlags.useFirebaseEmulator {
                    FirebaseStorageConfiguration(emulatorSettings: (host: "localhost", port: 9199))
                } else {
                    FirebaseStorageConfiguration()
                }
            }
            
            healthKit
            
            PaceSenseScheduler()
            Scheduler()
            CheckInStore()
            CareContactStore()
            CoachConversationStore()
            MedicationStore()
            AlertCenterStore()
            PlanEventStore()
            EventKitCalendarStore()
            
            KeychainStorage()
            llmRunner
            
            Notifications()
        }
    }
    
    private var llmRunner: LLMRunner {
        LLMRunner {
            LLMOpenAIPlatform(
                configuration: .init(authToken: .keychain(for: LLMOpenAIPlatform.self))
            )
            LLMGeminiPlatform(
                configuration: .init(authToken: .keychain(for: LLMGeminiPlatform.self))
            )
        }
    }
    
    private var accountEmulator: (host: String, port: Int)? {
        if FeatureFlags.useFirebaseEmulator {
            (host: "localhost", port: 9099)
        } else {
            nil
        }
    }
    
    private var firestore: Firestore {
        let settings = FirestoreSettings()
        if FeatureFlags.useFirebaseEmulator {
            settings.host = "localhost:8080"
            settings.cacheSettings = MemoryCacheSettings()
            settings.isSSLEnabled = false
        }
        
        return Firestore(
            settings: settings
        )
    }
    
    private var healthKit: HealthKit {
        HealthKit {
            // Steps and vitals from iPhone and paired Apple Watch flow through HealthKit.
            CollectSamples(.stepCount)
            CollectSamples(.heartRate)
            CollectSamples(.bodyMass)
            CollectSamples(.height)
            CollectSamples(.bloodPressureSystolic)
            CollectSamples(.bloodPressureDiastolic)
            CollectSamples(.bloodGlucose)
            RequestReadAccess(
                characteristic: [
                    HealthKitCharacteristic.dateOfBirth,
                    HealthKitCharacteristic.biologicalSex
                ]
            )
        }
    }
}
