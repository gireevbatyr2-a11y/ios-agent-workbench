# iOS Agent Workbench — initial design

**Status:** Bootstrap in progress · 2026-12-04

## Confirmed product intent

- Native iPhone/iPad app, targeting iOS 15 and later.
- One switch between local inference and connected provider APIs.
- Importable local models, a project workspace, multiple cooperating agents, and a broad tool/research area.
- Free provider routes with automatic failover when a configured route reports exhausted quota or rate limits.
- Build from GitHub Actions; no Ubuntu VM or permanent Linux host.
- The user has TrollStore and wants an unsigned device IPA artifact for their compatible device.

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
5. Scope and implement an optional device bridge for standard iOS file access and supported jailbreak environments.

## Safety and scope

Device tools should work only on the user's own or authorized device, use explicit scopes and an audit trail, and require confirmation before destructive writes or installs. Filza documents a `filza://view/<path>` handoff, but that opens a path in Filza; it is not a general agent API. Full filesystem access needs a separate, jailbreak-specific bridge. The first supported jailbreak and its access level remain a product decision. TrollStore supplies an unsigned-IPA installation path but does not by itself mean this app has a universal filesystem API.

References: [TrollStore](https://github.com/opa334/TrollStore) · [Filza user guide](https://www.tigisoftware.com/default?page_id=177)
