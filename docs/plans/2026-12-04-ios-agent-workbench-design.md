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

The app includes a four-role sequential agent workflow (planner, analyst, critic, synthesizer), Keychain-based credential storage, GGUF file import, a read-only file browser, explicit file attachment, and Filza handoff. Five cloud adapters are integrated: OpenRouter's `openrouter/free`, Google Gemini Developer API, Groq, NVIDIA NIM, and Cloudflare Workers AI. Provider requests have not yet been live-tested with user credentials. The browser opens one folder at a time, previews only text files up to 256 KB, and does not crawl or modify the device. Sending an attached file to a cloud agent requires a separate confirmation.

The normal sandboxed IPA is the stable version and has launched on-device. The previous TrollStore no-sandbox build crashed at launch. It has been removed from the default workflow. A minimal `AccessProbe` IPA is being added to test whether the entitlement itself launches and can list `/var/mobile`; it does not display file contents, make network requests, or change files. Keep the probe diagnostic-only until tested. Do not add a root helper or a new sandbox-escape exploit.

The current local GGUF path imports and stores a model but does not run inference yet. The four agents run sequentially; they are not an unlimited or always-on parallel swarm. iOS can suspend background work, so long tasks must be resumable and visibly checkpointed.

## Provider and cost rules

API keys are personal credentials and cannot be created or borrowed by the app. Users must obtain them from the provider; the app stores them in iOS Keychain. Use an official free route/model catalog where available and automatically fall back only to connected free routes on quota or rate-limit errors. The current verified set is OpenRouter free routing, Gemini free quota, Groq's free plan, NVIDIA free prototyping endpoints, and Cloudflare Workers AI's daily free allocation. Cloudflare paid-plan overage can be billed; Gemini accounts with billing enabled can incur costs. Quotas and model IDs change. Do not claim that an internet-wide list is permanently exhaustive, and never silently switch to a paid model.

## Interface direction

Use native SwiftUI controls, semantic system colors, standard navigation and forms, and four primary destinations: Chat, Agents, Projects, Settings. Keep setup details behind simple provider rows; do not expose endpoints or model IDs on the main screen. Show advanced filesystem behavior as a separate, opt-in diagnostic rather than a default mode.

## Platform and release constraints

- Minimum deployment target: iOS 15.
- The standard IPA remains sandboxed. The separate probe is TrollStore-only and uses only `com.apple.private.security.no-sandbox` to diagnose the launch failure; it is not a root process and does not imply write access to protected system volumes.
- GitHub Actions uses `macos-15-intel`; the previous successful build completed in under two minutes, avoiding the ARM runner queue delay.
- Physical verification is required for TrollStore entitlement behavior, Filza handoff, and local model memory/performance.- The user's reference device is iPhone 12 on iOS 16.6. TrollStore supports this OS range, but the no-sandbox entitlement build crashed; the separate probe only lists `/var/mobile` and displays a result, with no file contents, writes, or network use.
- Official Filza has a TrollStore build for iOS 15+, but some variants omit its URL scheme. FilzaJailedDS, FilzaSlop, Filza-27, and 3105 are documented for newer iOS ranges and do not list iOS 16.6. 3105 includes GPLv3 components. No code from these projects is bundled.

## Sequence

1. Keep the ordinary sandboxed TrollStore IPA as the stable build; test the no-sandbox Access Probe separately.
2. Live-test the five free-route adapters after the user adds their own keys; refine quota cooldowns from actual responses.
3. Integrate a local GGUF runtime and validate iOS 15 compatibility, memory handling, and device performance.
4. Add resumable agent checkpoints and a permission-scoped tool registry.
5. Expand device access only after physical tests; keep read-only default and explicit confirmation before any change or remote transfer.
