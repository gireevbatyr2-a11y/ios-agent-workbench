# iOS Agent Workbench

Native iOS 15+ AI workspace with a clear Local/Cloud switch, a four-role agent workflow, a read-only file browser, and simple provider settings. The standard TrollStore IPA launched on a physical device. Local GGUF inference is not integrated yet.

## Current build

- SwiftUI app generated from `project.yml`; minimum target iOS 15.
- The standard sandboxed IPA is the stable build.
- The previous extended IPA crashed at launch, so it is no longer distributed by the workflow. A tiny `Access Probe` IPA now checks the TrollStore no-sandbox entitlement without reading file contents, changing files, or using the network.
- The probe is for diagnosis only. Do not treat extended filesystem access as working until it launches and reports a successful check on a device.
- The Files screen uses Apple's document picker and an optional Filza handoff; it does not enumerate the filesystem. Preview is limited to text files up to 256 KB. The user must choose a file, attach it to a task, and confirm before remote transfer.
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

Push code to `main` or run the `iOS build and TrollStore IPA` workflow. It produces the Simulator app, `AgentWorkbench-TrollStore.ipa` (stable), and `AgentWorkbench-Access-Probe.ipa` (diagnostic). Install the stable IPA through TrollStore. Install the probe only if testing the extended-access crash; the app itself shows whether `/var/mobile` can be listed.

## Next

1. Test the small no-sandbox Access Probe on the iPhone; the regular sandboxed IPA remains the stable version.
2. Verify the five provider adapters with user-created keys and keep fallback on free routes only.
3. Integrate a local GGUF inference runtime compatible with iOS 15 and test memory limits on-device.
4. Expand resumable, user-approved agent tools without silent file uploads or paid-model fallbacks.

## iOS 16.6 research

Official Filza 5.0.1 beta 6 lists iOS 15+ and has both a normal TrollStore IPA and a separate build without the `filza://` URL scheme; the app's handoff needs the normal build. FilzaJailedDS lists iOS 17–18.7.1 and 26.0–26.0.1; FilzaSlop and Filza-27 focus on iOS 18/26/27 and start at iOS 17. 3105 and visible forks list iOS 17/18/26 and selected iOS 27 betas, not iOS 16.6; original 3105 portions are GPLv3. None are bundled, and their exploit code is not used. See [official Filza](https://www.tigisoftware.com/default?p=439), [FilzaJailedDS](https://github.com/34306/FilzaJailedDS), [FilzaSlop](https://github.com/0xjohnnydev/FilzaSlop), [Filza-27](https://github.com/NightVibes33/Filza-27), and [3105](https://github.com/YangJiiii/3105).
