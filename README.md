# iOS Agent Workbench

A native iOS 15+ AI workbench with two modes: on-device models and provider APIs. The first build establishes the SwiftUI app shell, secure provider-key storage, GGUF file import, and macOS GitHub Actions builds. Agent orchestration, the local inference runtime, and deeper GitHub controls are staged work—not represented as working features until implemented and tested.

## Current build

- Minimum deployment target: iOS 15.0.
- App: SwiftUI, native iOS project generated from `project.yml` with XcodeGen.
- CI: GitHub Actions builds the iOS Simulator app and packages an unsigned device `.ipa` on a macOS runner.
- Installation: the unsigned IPA is intended for TrollStore on a compatible device; this is not an App Store-signed release.
- Provider credentials: entered by the user in the app and stored in iOS Keychain; no API key is embedded in the repository.
- Free-tier fallback: the router tries connected providers in order and can move on after a quota/rate-limit failure. The first version does not guarantee every provider is free; users must verify account billing and model pricing before adding a key. Free availability and quotas change frequently.

## Build in GitHub Actions

Pushes to `main` run `.github/workflows/ios-build.yml`. The workflow uploads both the Simulator `.app` and an unsigned device `.ipa` as artifacts. Download the IPA from the successful run and install it with TrollStore on a compatible device. No Apple signing secrets are required for this artifact. Do not paste provider API keys into chat or source files.

## Product direction

See `docs/plans/2026-12-04-ios-agent-workbench-design.md` for the initial scope. Device-level jailbreak and Filza integration still needs a separately scoped, opt-in tool bridge.
