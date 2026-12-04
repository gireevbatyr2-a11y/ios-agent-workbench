# iOS Agent Workbench

A native iOS 15+ AI workbench with local-model and provider modes, a project workspace, cooperating agents, and user-approved tools. The first four-role agent pipeline and TrollStore IPA packaging now build in GitHub Actions; local GGUF inference and device-file tools remain unfinished.

## Current build

- SwiftUI app generated from `project.yml` with XcodeGen; minimum target iOS 15.
- GitHub Actions is configured to build the Simulator app and package two device IPAs: a standard sandboxed IPA and an optional TrollStore-only extended IPA.
- The extended IPA applies TrollStore's documented `com.apple.private.security.no-sandbox` entitlement with `ldid`. It does not include root-helper or platform-application entitlements and is not an App Store build.
- GitHub Actions completed successfully on a hosted macOS runner (run `47389086545`); both device IPA variants were produced.
- Provider keys are entered by the user and stored in iOS Keychain; no key is embedded in the repository.
- Automatic fallback is limited to connected providers and quota/rate-limit failures. The first version does not guarantee every route is free; verify account billing and model pricing before connecting a provider.

## Build artifacts

Push to `main` or run the `iOS build and TrollStore IPA` workflow. The successful run [47389086545](https://github.com/gireevbatyr2-a11y/ios-agent-workbench/actions/runs/47389086545) uploaded the Simulator `.app`, `AgentWorkbench-TrollStore.ipa` (sandboxed), and `AgentWorkbench-TrollStore-Extended.ipa` (TrollStore-only extended access). The extended entitlement removes the app sandbox on compatible TrollStore installations, but does not make the process root or grant guaranteed write access to protected system volumes. Device tools must remain opt-in, read-only by default, and must ask before sending file contents to a provider.

## Product direction

See `docs/plans/2026-12-04-ios-agent-workbench-design.md`. The standard app uses iOS document access; the extended IPA is an optional, consent-gated path for device files, with Filza handoff where useful. No jailbreak is required for the initial device-access mode. Do not paste provider API keys into chat or source files.
