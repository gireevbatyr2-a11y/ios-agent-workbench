# iOS Agent Workbench — active design

**Status:** Standard TrollStore IPA confirmed on-device; five provider routes integrated; selected-folder workspace compiled; full device filesystem access intentionally out of scope · 2026-12-04

## Confirmed product intent

- Native iPhone/iPad app targeting iOS 15 and later.
- One obvious switch between local inference and connected cloud providers.
- A project workspace rooted in a folder explicitly selected through Files, cooperating agents, and user-approved tools; no full-device/root filesystem access without a supported system mechanism.
- Free model routes with automatic failover only to connected free routes; never silently switch to paid models.
- Build through GitHub Actions; no Linux VM or permanent server for iOS packaging.
- Use TrollStore where available; avoid requiring a jailbreak for the initial device-tool workflow.

## Current implementation

The app includes a four-role sequential agent workflow (planner, analyst, critic, synthesizer), Keychain-based credential storage, GGUF file import, a user-selected folder bookmark, and an optional Filza handoff for that folder. Five cloud adapters are integrated: OpenRouter's `openrouter/free`, Google Gemini Developer API, Groq, NVIDIA NIM, and Cloudflare Workers AI. Provider requests have not yet been live-tested with user credentials. The app reads UTF-8 text files up to 256 KB only inside the user-selected workspace. Attaching a file and sending it to a cloud agent require separate explicit actions; device paths are not sent.

The earlier normal sandboxed TrollStore IPA launched on-device. The current build adds the selected-folder workspace and has compiled successfully in CI; its physical behavior still needs verification. A private no-sandbox experiment crashed and has been removed. Do not embed Filza binaries, request private sandbox entitlements, add a root helper, or implement a new sandbox-escape exploit. The supported file boundary is the folder the user chose in Apple's document picker.

The current local GGUF path imports and stores a model but does not run inference yet. The four agents run sequentially; they are not an unlimited or always-on parallel swarm. iOS can suspend background work, so long tasks must be resumable and visibly checkpointed.

## Provider and cost rules

API keys are personal credentials and cannot be created or borrowed by the app. Users must obtain them from the provider; the app stores them in iOS Keychain. Use an official free route/model catalog where available and automatically fall back only to connected free routes on quota or rate-limit errors. The current verified set is OpenRouter free routing, Gemini free quota, Groq's free plan, NVIDIA free prototyping endpoints, and Cloudflare Workers AI's daily free allocation. Cloudflare paid-plan overage can be billed; Gemini accounts with billing enabled can incur costs. Quotas and model IDs change. Do not claim that an internet-wide list is permanently exhaustive, and never silently switch to a paid model.

## Interface direction

Use native SwiftUI controls, semantic system colors, standard navigation and forms, and four primary destinations: Chat, Agents, Projects, Settings. Keep setup details behind simple provider rows; do not expose endpoints or model IDs on the main screen. The Projects tab grants access only to a folder explicitly selected in Files, with file attachment and cloud transfer each requiring a user action.

## Platform and release constraints

- Minimum deployment target: iOS 15.
- The distributable IPA is sandboxed and uses Apple's folder picker with a security-scoped bookmark. Read/write scope is limited to the selected workspace; no full root access is claimed.
- GitHub Actions uses `macos-15-intel`; the previous successful build completed in under two minutes, avoiding the ARM runner queue delay.
- Physical verification is required for folder access, Filza handoff, and local-model memory/performance on the user's device.
- Official Filza 5.0.1 beta 6 lists iOS 15+ support; its normal TrollStore build has a `filza://` URL scheme, while a hidden variant does not. FilzaJailedDS targets iOS 17–18.7.1/26.0–26.0.1; FilzaSlop and Filza-27 focus on iOS 18/26/27; 3105 and notable forks list iOS 17/18/26 and selected iOS 27 betas. None publish iOS 16.6 support. 3105 includes GPLv3 code. We do not bundle these projects or their exploit code.

## Sequence

1. Smoke-test the selected-folder workflow and Filza handoff on supported iOS 15+ hardware.
2. Live-test the five free-route adapters after the user adds their own keys; refine quota cooldowns from actual responses.
3. Integrate a local GGUF runtime and validate iOS 15 compatibility, memory handling, and device performance.
4. Add resumable agent checkpoints and a permission-scoped tool registry; keep all file operations inside the selected folder and require confirmation for writes.
