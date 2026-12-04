# iOS Agent Workbench — active design

**Status:** Standard IPA confirmed on-device; extended-access diagnosis in progress · 2026-12-04

## Confirmed product intent

- Native iPhone/iPad app targeting iOS 15 and later.
- One obvious switch between local inference and connected cloud providers.
- A project workspace, cooperating agents, user-approved tools, and a read-only device file browser.
- Free model routes with automatic failover only to connected free routes; never silently switch to paid models.
- Build through GitHub Actions; no Linux VM or permanent server for iOS packaging.
- Use TrollStore where available; avoid requiring a jailbreak for the initial device-tool workflow.

## Current implementation

The app includes a four-role sequential agent workflow (planner, analyst, critic, synthesizer) routed through connected providers, Keychain-based credential storage, GGUF file import, a read-only file browser, explicit file attachment, and a Filza handoff. The browser opens one folder at a time, previews only text files up to 256 KB, and does not crawl or modify the device. Sending an attached file to a cloud agent requires a separate confirmation.

The normal sandboxed IPA is the stable version and has launched on-device. The previous TrollStore no-sandbox build crashed at launch. It has been removed from the default workflow. A minimal `AccessProbe` IPA is being added to test whether the entitlement itself launches and can list `/var/mobile`; it does not display file contents, make network requests, or change files. Keep the probe diagnostic-only until tested. Do not add a root helper or a new sandbox-escape exploit.

The current local GGUF path imports and stores a model but does not run inference yet. The four agents run sequentially; they are not an unlimited or always-on parallel swarm. iOS can suspend background work, so long tasks must be resumable and visibly checkpointed.

## Provider and cost rules

API keys are personal credentials and cannot be created or borrowed by the app. Users must obtain them from the provider; the app stores them in iOS Keychain. Use an official free route/model catalog where available and automatically fall back only to connected free routes on quota or rate-limit errors. Free plans and model availability can change, and an account with billing enabled may incur charges; show that clearly before a provider is connected. The catalog should be extensible, but must not claim that a changing internet-wide list is permanently exhaustive.

## Interface direction

Use native SwiftUI controls, semantic system colors, standard navigation and forms, and four primary destinations: Chat, Agents, Projects, Settings. Keep setup details behind simple provider rows; do not expose endpoints or model IDs on the main screen. Show advanced filesystem behavior as a separate, opt-in diagnostic rather than a default mode.

## Platform and release constraints

- Minimum deployment target: iOS 15.
- The standard IPA remains sandboxed. The separate probe is TrollStore-only and uses only `com.apple.private.security.no-sandbox` to diagnose the launch failure; it is not a root process and does not imply write access to protected system volumes.
- GitHub Actions uses `macos-15-intel`; the previous successful build completed in under two minutes, avoiding the ARM runner queue delay.
- Physical verification is required for TrollStore entitlement behavior, Filza handoff, and local model memory/performance.

## Sequence

1. Maintain the stable sandboxed IPA and diagnose the failing extended entitlement with the small probe.
2. Finish the native settings flow and implement a vetted, expandable free-provider catalog with quota-aware fallback.
3. Integrate a local GGUF runtime and validate iOS 15 compatibility, memory handling, and device performance.
4. Add resumable agent checkpoints and a permission-scoped tool registry.
5. Expand device access only after physical tests; keep read-only default and explicit confirmation before any change or remote transfer.
