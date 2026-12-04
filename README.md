# iOS Agent Workbench

Native iOS 15+ AI workspace with a Local/Cloud switch, a four-role agent workflow, and a user-selected project folder. The earlier sandboxed baseline launched on-device; the current build compiles in CI and adds the chosen-folder workspace, which still needs physical verification. Agents can read a selected text file only after confirmation; full-device/root access is not available without a supported system-level method. Local GGUF inference is not integrated yet.

## Current build

- SwiftUI app generated from `project.yml`; minimum target iOS 15.
- The main app is a standard sandboxed IPA with no private entitlements. The separate no-sandbox experiment crashed and has been removed.
- The Projects screen uses Apple's folder picker and a security-scoped bookmark. The app browses only inside the folder the user selected, can create project subfolders there, and previews UTF-8 text files up to 256 KB.
- A selected file is attached to an agent task only after the user taps “К задаче”; sending it to providers requires a second confirmation. Absolute device paths are not sent.
- Filza is an optional handoff for the selected folder when the installed Filza build supports its URL scheme; Filza itself is not embedded.
- Provider keys must be created by the user with each provider; they are stored in iOS Keychain and are never embedded in the app. Free quotas and billing are controlled by provider accounts, so the app cannot promise every API will always remain free.
- The workflow uses a standard Intel macOS 15 runner. Linux can run static checks, but the iOS SDK build and IPA packaging run on macOS.

## Connected provider routes

- OpenRouter `openrouter/free` — one key for its changing free-model pool.
- Google Gemini Developer API — free quota depends on model and account; disable billing for a hard $0 ceiling.
- Groq — free plan with rate limits.
- NVIDIA NIM — free prototyping endpoints, rate-limited.
- Cloudflare Workers AI — 10,000 Neurons/day on the Free plan; paid accounts can be billed above that allocation.

Create each key in the provider's own account. The app stores it in iOS Keychain and automatically tries the next connected free route when it detects a quota or rate-limit failure. No provider list can be permanently exhaustive; plans and model IDs change. The app does not create accounts, borrow keys, or guarantee that a provider with billing enabled cannot charge.

## Build

Push code to `main` or run the `iOS build and TrollStore IPA` workflow. The latest successful run is [#47420522243](https://github.com/gireevbatyr2-a11y/ios-agent-workbench/actions/runs/47420522243). It produces the Simulator app and one standard sandboxed `AgentWorkbench-TrollStore.ipa`. Install that IPA through TrollStore.

## Next

1. Test the selected-folder workflow and Filza handoff on a supported iOS 15+ device.
2. Verify the five provider adapters with user-created keys and keep fallback on free routes only.
3. Integrate a local GGUF inference runtime compatible with iOS 15 and test memory limits on-device.
4. Add file operations only inside the selected workspace, with explicit approval for each write; keep agent work resumable and visible.

## iOS 16.6 research

Official Filza 5.0.1 beta 6 lists iOS 15+ and has both a normal TrollStore IPA and a separate build without the `filza://` URL scheme; the app's handoff needs the normal build. FilzaJailedDS lists iOS 17–18.7.1 and 26.0–26.0.1; FilzaSlop and Filza-27 focus on iOS 18/26/27 and start at iOS 17. 3105 and visible forks list iOS 17/18/26 and selected iOS 27 betas, not iOS 16.6; original 3105 portions are GPLv3. None are bundled, and their exploit code is not used. See [official Filza](https://www.tigisoftware.com/default?p=439), [FilzaJailedDS](https://github.com/34306/FilzaJailedDS), [FilzaSlop](https://github.com/0xjohnnydev/FilzaSlop), [Filza-27](https://github.com/NightVibes33/Filza-27), and [3105](https://github.com/YangJiiii/3105).
