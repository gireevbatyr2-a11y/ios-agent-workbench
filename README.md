# iOS Agent Workbench

Native iOS 15+ AI workspace with a clear Local/Cloud switch, a four-role agent workflow, a read-only file browser, and simple provider settings. The standard TrollStore IPA launched on a physical device. Local GGUF inference is not integrated yet.

## Current build

- SwiftUI app generated from `project.yml`; minimum target iOS 15.
- The standard sandboxed IPA is the stable build.
- The previous extended IPA crashed at launch, so it is no longer distributed by the workflow. A tiny `Access Probe` IPA now checks the TrollStore no-sandbox entitlement without reading file contents, changing files, or using the network.
- The probe is for diagnosis only. Do not treat extended filesystem access as working until it launches and reports a successful check on a device.
- The app's device browser is read-only. It shows one folder at a time, previews selected text files up to 256 KB, and only attaches a file to an agent task after an explicit tap. Remote transfer requires a separate confirmation.
- Provider keys must be created by the user with each provider; they are stored in iOS Keychain and are never embedded in the app. Free quotas and billing are controlled by provider accounts, so the app cannot promise every API will always remain free.
- The workflow uses a standard Intel macOS 15 runner. Linux can run static checks, but the iOS SDK build and IPA packaging run on macOS.

## Build

Push code to `main` or run the `iOS build and TrollStore IPA` workflow. It produces the Simulator app, `AgentWorkbench-TrollStore.ipa` (stable), and `AgentWorkbench-Access-Probe.ipa` (diagnostic). Install the stable IPA through TrollStore. Install the probe only if testing the extended-access crash; the app itself shows whether `/var/mobile` can be listed.

## Next

1. Diagnose the extended IPA using the small probe; keep the stable IPA as the default.
2. Finish the native settings and provider setup flow, then expand the vetted free-model catalog.
3. Integrate a local GGUF inference runtime compatible with iOS 15 and test memory limits on-device.
4. Add resumable, user-approved agent tools without silent file uploads or paid-model fallbacks.
