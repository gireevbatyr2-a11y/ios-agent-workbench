# iOS Agent Workbench — initial design

**Status:** Bootstrap in progress · 2026-12-04

## Confirmed product intent

- Native iPhone/iPad app, targeting iOS 15 and later.
- One switch between local inference and connected provider APIs.
- Importable local models, a project workspace, multiple cooperating agents, and a broad tool/research area.
- Free provider routes with automatic failover when a configured route reports exhausted quota or rate limits.
- Build from GitHub Actions; no Ubuntu VM or permanent Linux host.
- The user has TrollStore and wants an unsigned device IPA artifact for their compatible device.
- Current device setup is Filza + TrollStore; the user may install Dopamine Roothide and wants agent tools for the device, matched to supported iOS/device combinations.

## First implementation boundary

Start with a private repository, buildable SwiftUI shell, provider settings backed by Keychain, GGUF model-file library, workspace/agent screens, and macOS GitHub Actions that produce both a Simulator app and an unsigned device IPA for TrollStore. Keep model inference and agent execution explicit: a screen or selection is not treated as a working runtime until its integration passes a real build and device test.

## Model routing rules

Provider keys belong to the user and must be entered in the app; the app cannot create accounts or obtain keys for users. Default to explicitly free model routes. On quota/rate-limit errors, try the next enabled provider; never silently cross into paid models. Provider quotas and free model catalogs change, so show the observed failure and allow a cooldown/retry rather than claiming fixed or unlimited free capacity. Offer a custom compatible endpoint for providers not yet in the built-in catalog.

## Platform and release constraints

- iOS 15 is the minimum target. The local inference library must be tested against that target and on physical devices; simulator compilation does not prove that a model fits a phone's memory or runs acceptably.
- iOS may suspend work in the background. Long-running multi-agent jobs should be resumable and visibly checkpointed, not promised as an always-on server.
- GitHub Actions can compile a Simulator app and package an unsigned device IPA. The user plans to install it through TrollStore on a compatible device; this is not an App Store distribution build and requires no Apple signing secrets.
- Repository visibility stays private unless the user asks otherwise.

## Sequence

1. Bootstrap app, model-file import, secure credential storage, simulator CI, and unsigned TrollStore IPA packaging.
2. Implement and test provider adapters, a free-model catalog, and quota-aware fallback with a clear cost guard.
3. Integrate a local GGUF inference runtime; validate iOS 15 compatibility, memory handling, and device performance.
4. Add durable project files, agent orchestration/checkpoints, and user-authorized tools, then expand provider coverage.
5. Implement standard iOS file access and Filza handoff, then an optional, capability-scoped helper for Dopamine Roothide after validating the exact device/iOS matrix.

## Safety and scope

Device tools are for the user's own or authorized device, with capability scopes and an audit trail. A normal TrollStore-installed app is not automatically a universal filesystem agent; broader entitlements are device/version-dependent and must be tested. Start with the app workspace, iOS document picker, and Filza handoff. Filza documents `filza://view/<path>` for opening a path in Filza, not a general agent API. Full device access is an optional helper integrated with an already active, supported jailbreak environment; do not implement a new sandbox-escape exploit. Dopamine Roothide is rootless and its supported device/iOS matrix varies by release. Default to read-only; preview and confirm writes, deletes, installs, or system changes, with a backup where feasible. Validate each capability against the exact device model, iOS build, jailbreak version, and bootstrap before enabling it. TrollStore is the installation path, not a universal filesystem API.

References: [TrollStore](https://github.com/opa334/TrollStore) · [Filza user guide](https://www.tigisoftware.com/default?page_id=177) · [Dopamine Roothide support matrix](https://github.com/roothide/Dopamine-roothide/blob/3.x/Dopamine.md)
