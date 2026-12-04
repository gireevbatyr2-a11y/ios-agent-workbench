# Project guidance

- Keep the app compatible with iOS 15+, SwiftUI, XcodeGen, and the existing bundle identifier. Read `README.md` and the active plan under `docs/plans/` before changing product behavior.
- Build and package through `.github/workflows/ios-build.yml` on macOS; Linux can lint and inspect files but cannot produce the native iOS IPA.
- Do not add private entitlements or sandbox-escape techniques. File access stays inside a folder the user explicitly selects with the iOS Files picker; show readable errors when access or selection fails.
- Only attach file or folder contents to an AI request after the user explicitly chooses them. Explain that the chosen content will be sent to the selected provider before sending.
- Never embed provider keys in source. Store user-supplied keys in iOS Keychain and label free-tier limits clearly.
- Keep the UI native and plain-language; prefer a small number of clear actions over exposing implementation details.
