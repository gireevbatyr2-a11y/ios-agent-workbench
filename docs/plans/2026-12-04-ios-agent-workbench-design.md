# iOS Agent Workbench — active design

**Status:** Standard IPA confirmed on-device; five provider routes integrated; no-sandbox probe built and awaiting physical test · 2026-12-04

## Confirmed product intent

- Native iPhone/iPad app targeting iOS 15 and later.
- One obvious switch between local inference and connected cloud providers.
- A project workspace, cooperating agents, user-approved tools, and a read-only device file browser.
- Free model routes with automatic failover only to connected free routes; never silently switch to paid models.
- Build through GitHub Actions; no Linux VM or permanent server for iOS packaging.
- Use TrollStore where available; avoid requiring a jailbreak for the initial device-tool workflow.

## Current implementation

The app includes a four-role sequential agent workflow (planner, analyst, critic, synthesizer), Keychain-based credential storage, GGUF file import, Apple's document picker, and an optional Filza handoff. Five cloud adapters are integrated: OpenRouter's `openrouter/free`, Google Gemini Developer API, Groq, NVIDIA NIM, and Cloudflare Workers AI. Provider requests have not yet been live-tested with user credentials. A user-selected text file is previewed up to 256 KB; attaching it to a task and sending it to a cloud agent are separate, explicit actions.

The normal sandboxed IPA is the stable version and has launched on-device. The previous TrollStore no-sandbox build crashed at launch, so it is no longer distributed as the main app. A minimal `AccessProbe` IPA is built separately to test whether the entitlement itself launches and can list `/var/mobile`; it does not display file contents, make network requests, or change files. Keep the probe diagnostic-only until physically tested. Do not add a root helper or a new sandbox-escape exploit.

The current local GGUF path imports and stores a model but does not run inference yet. The four agents run sequentially; they are not an unlimited or always-on parallel swarm. iOS can suspend background work, so long tasks must be resumable and visibly checkpointed.

## Provider and cost rules

API keys are personal credentials and cannot be created or borrowed by the app. Users must obtain them from the provider; the app stores them in iOS Keychain. Use an official free route/model catalog where available and automatically fall back only to connected free routes on quota or rate-limit errors. The current verified set is OpenRouter free routing, Gemini free quota, Groq's free plan, NVIDIA free prototyping endpoints, and Cloudflare Workers AI's daily free allocation. Cloudflare paid-plan overage can be billed; Gemini accounts with billing enabled can incur costs. Quotas and model IDs change. Do not claim that an internet-wide list is permanently exhaustive, and never silently switch to a paid model.

## Interface direction

Use native SwiftUI controls, semantic system colors, standard navigation and forms, and four primary destinations: Chat, Agents, Projects, Settings. Keep setup details behind simple provider rows; do not expose endpoints or model IDs on the main screen. Show advanced filesystem behavior as a separate, opt-in diagnostic rather than a default mode.

## Platform and release constraints

- Minimum deployment target: iOS 15.
- The standard IPA remains sandboxed. The separate probe is TrollStore-only and uses only `com.apple.private.security.no-sandbox` to diagnose the launch failure; it is not a root process and does not imply write access to protected system volumes.
- GitHub Actions uses `macos-15-intel`; the previous successful build completed in under two minutes, avoiding the ARM runner queue delay.
- Physical verification is required for the TrollStore entitlement probe, Filza handoff, and local-model memory/performance. The reference device is an iPhone 12 on iOS 16.6.
- The no-sandbox IPA crashed on that device; the separate probe only lists `/var/mobile` and displays a result, with no file contents, writes, or network use.
- Official Filza 5.0.1 beta 6 lists iOS 15+ support; its normal TrollStore build has a `filza://` URL scheme, while a hidden variant does not. FilzaJailedDS targets iOS 17–18.7.1/26.0–26.0.1; FilzaSlop and Filza-27 focus on iOS 18/26/27; 3105 and notable forks list iOS 17/18/26 and selected iOS 27 betas. None publish iOS 16.6 support. 3105 includes GPLv3 code. We do not bundle these projects or their exploit code.

## Sequence

1. Keep the ordinary sandboxed TrollStore IPA as the stable build; test the no-sandbox Access Probe separately.
2. Live-test the five free-route adapters after the user adds their own keys; refine quota cooldowns from actual responses.
3. Integrate a local GGUF runtime and validate iOS 15 compatibility, memory handling, and device performance.
4. Add resumable agent checkpoints and a permission-scoped tool registry.
5. Expand device access only after physical tests; keep read-only default and explicit confirmation before any change or remote transfer.
