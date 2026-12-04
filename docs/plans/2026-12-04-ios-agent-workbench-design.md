# iOS Agent Workbench — initial design

**Status:** Bootstrap in progress · 2026-12-04

## Confirmed product intent

- Native iPhone/iPad app targeting iOS 15 and later.
- One switch between local inference and connected provider APIs.
- Importable local models, a project workspace, cooperating agents, and a broad tool/research area.
- Free model routes with automatic failover after a configured provider reports quota exhaustion or rate limiting; never silently switch to a paid model.
- Build through GitHub Actions; no Ubuntu VM or permanent Linux host.
- Install through TrollStore and hand files to Filza when useful; prefer no jailbreak for the first device-tool version.
- The first device compatibility target is iOS 16.6.

## First implementation boundary

Keep the ordinary iOS app sandboxed. Package a second, clearly labelled TrollStore-only IPA with the documented `com.apple.private.security.no-sandbox` entitlement, added with `ldid`. Do not add root-helper, platform-application, or launch-daemon entitlements. The extended app is not a root process and does not promise write access to protected system volumes.

## Model routing rules

Provider keys belong to the user and must be entered in the app; the app cannot create accounts or obtain keys for users. Default to verified free model routes. On quota/rate-limit errors, try the next enabled provider; never silently cross into paid models. Provider quotas and catalogs change, so show the failure and allow cooldown/retry. Offer a custom compatible endpoint for providers not yet in the built-in catalog. Keep credentials in Keychain.

## Platform and release constraints

- iOS 15 is the minimum target. The local inference library must be tested against that target and on physical devices; simulator compilation does not prove that a model fits a phone's memory or runs acceptably.
- iOS may suspend work in the background. Long-running multi-agent jobs should be resumable and visibly checkpointed, not promised as an always-on server.
- GitHub Actions is configured to build a Simulator app and package standard and TrollStore-extended IPAs, but GitHub currently rejects dispatches with HTTP 422 because Actions is disabled for this account. Repository-level Actions are enabled; no build has run yet.
- The TrollStore-specific entitlement is not for App Store distribution. The standard IPA remains sandboxed.

## Device-tool safeguards

The extended profile may access files outside the app container on compatible TrollStore installations. It starts with read-only, user-selected paths; no automatic device-wide crawl or upload to an AI provider. Before any file content is sent to a remote provider, the user must approve that transfer. Writes, deletes, installs, and other device changes require a separate confirmation and a recoverable backup where feasible. Filza integration is a handoff/open-in path, not a general agent API. Do not develop a new sandbox-escape exploit or include a root helper.

## Sequence

1. Bootstrap app shell, model-file import, Keychain credential storage, and GitHub Actions IPA packaging.
2. Implement and test provider adapters, a free-model catalog, and quota-aware fallback with a clear cost guard.
3. Integrate a local GGUF inference runtime; validate iOS 15 compatibility, memory handling, and device performance.
4. Add durable project files, agent orchestration/checkpoints, and scoped tools, then expand provider coverage.
5. Implement the consent-gated device file browser and Filza handoff; validate the extended IPA on the iOS 16.6 target before enabling file tools.

References: [TrollStore](https://github.com/opa334/TrollStore) · [Apple app sandbox](https://support.apple.com/guide/security/app-sandbox-sec15bfe098e/web) · [Filza user guide](https://www.tigisoftware.com/default?page_id=177)
