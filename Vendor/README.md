# Vendored SpeziLLM

Local checkout of [StanfordSpezi/SpeziLLM](https://github.com/StanfordSpezi/SpeziLLM) with one build fix for Xcode 26 / Swift 6.2+:

- `Sources/GeneratedOpenAIClient/openapi-generator-config.yaml`: `accessModifier: public` (upstream uses `package`, which produces `package import` that conflicts with SwiftPM’s generated `resource_bundle_accessor.swift`).

Re-apply that one-line change if you refresh the vendor checkout.
