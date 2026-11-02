# Buy or Pass

iPhone profit calculator for Canadian resellers: scan, enter buy and sell prices, get BUY or PASS after tax, platform fees and shipping.

## Open in Xcode

Double-click `AlYaDaGec.xcworkspace`, choose the **AlYaDaGec** scheme and an iPhone simulator (or your iPhone), then press Run (⌘R). Tests: ⌘U.

The Xcode project is generated from `App/project.yml`. After adding or removing files, regenerate it with `brew install xcodegen` then `cd App && xcodegen generate`, or push a commit whose message contains `[xcodeproj]` and CI publishes it to the `xcodeproj` branch.

## Layout

- `Core/` — Swift package with all money logic (tax rates, fees, calculator, settings, CSV). `cd Core && swift test`.
- `App/` — SwiftUI app: SwiftData storage, VisionKit barcode scanner, StoreKit 2 Pro subscription.
- `docs/` — design spec, implementation plan, App Store listing text, privacy policy, screenshots.

## CI

`.github/workflows/ci.yml` runs Core and app tests on macOS for every push. Add `[screenshots]` to a commit message to regenerate App Store screenshots (iPhone 16 Pro Max, 1320×2868) on the `screenshots` branch.
