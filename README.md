# AutoDrop Keyboard Pro (iOS 15.0+)

Native iOS Custom Keyboard (`UIInputViewController`) and pure UIKit Host App (`AppDelegate` + `MainViewController`) built with XcodeGen (`project.yml`) and zero entitlements for clean KSign/ESign/Sideloadly signing.

## Key Features

- **Zero-Crash Extension Architecture**: Pure `rootContainerView` layout (`UILayoutPriority(999)`), `hasFullAccess`-guarded haptics, responsive Globe (`handleInputModeList` + `advanceToNextInputMode` fallback), zero `.entitlements`, and `XPC!` / `AutoDropKeyboardExt.KeyboardViewController` principal class setup.
- **Overdrive Speed Engine (Strict 1-Char `.touchDown`)**:
  - `OFF`: Standard QWERTY typing with zero auto-drop
  - `ABC`: Single-letter instant insert + configurable ABC Flush Delay (`0ms–40ms`, default `10ms`)
  - `123`: Fast Numpad with 4 instant triggers (`Pause` `40–1000ms` default `160ms`, `1-Dig`, `2-Dig`, `3-Dig`)
  - `WORD`: Fast QWERTY typing (`On Pause` `150–2000ms` default `400ms`, `On Space`, `On Both`)
  - **Dedicated Dot (`.`) Key**: Bottom-right `#FF599E` accent key inserts `.` without moving to a new line, plus optional `Auto-Dot Before Drop` and `Dot-Only (No Newline)` toggles
- **Theme & Gallery Photo Studio**: 6 built-in themes (`Dark Pink Pro`, `AMOLED Black`, `Cyber Neon`, `Midnight Purple`, `Emerald Stealth`, `Clean White Pink`), custom accent swatches, key text color toggle, dim overlay (`0–85%`), key opacity (`15–100%`), key borders, and `PHPickerViewController` low-RAM gallery background (`<= 900px` JPEG `0.8`) synced to the keyboard via clipboard (`AUTODROP1:...` or image paste).
- **Smart Context Auto-Detection, Profiles & Live Resizer**: Auto-switches to Fast Numpad on numeric fields, supports 1-tap `Default` / `Game` / `Chat` profile presets, and includes an inline settings & live resizer drawer (`180pt–340pt` height, `14pt–24pt` font, `3pt`/`6pt` gap, haptics).

## Building Locally (macOS)

```bash
brew install xcodegen
xcodegen generate
open AutoDropKeyboard.xcodeproj
```

CI builds both `iphonesimulator` and unsigned `iphoneos` `.xcarchive`, runs strict `PlistBuddy` + `arm64` Mach-O + `otool -ov` verification checks, and outputs `AutoDropKeyboard.ipa` via `.github/workflows/build-ipa.yml`.
