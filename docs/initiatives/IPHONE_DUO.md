# iPhone Duo

Branch `duo-support` starts at `a09511c`. The keyboard performance fix
(`adf3e0a`) can ship independently of the tabletop layout (`33ad7d5`).

## Implementation

- The keyboard publishes measured height changes above half a point. The
  measurement can repeat without invalidating the overlay indefinitely.
- On iOS 27.1 and later, SwiftUI's `GeometryProxy.reservedRegions(kind:)`
  supplies the horizontal division. `onHingeChange` refreshes the query
  on status changes that leave the window size alone. An active horizontal
  fold gives the guest picture the upper portion and a visible keyboard
  the lower portion. A vertical division uses the ordinary layout.
- `OverlayState.applyPictureInset()` is the sole writer of the existing
  presentation inset. It reapplies when the keyboard style or fold geometry
  changes, including window-height changes at a fixed fold position.
- Xcode 27.2 and the installed iOS 27.2 SDK compiled both builds. The
  combined simulator application's minimum OS is 17.0. The SDL simulator
  slice matches the local patched SDL3 build byte for byte. The Duo work
  uses the existing SDL and WinUAE code.

## Simulator evidence, 2026-12-09

| Check | Result |
| --- | --- |
| Folded Duo, outer display | Final build shows the AROS boot animation. SDL reports a 1398 × 2034 output, matching the active display. |
| Keyboard performance, folded Duo | Median app CPU with the keyboard open fell from 103.1% to 17.2% in the short simulator sample. The quick controls visibly clear the keyboard. [Measurement](../PERFORMANCE_BASELINE.md) |
| Conventional iPhone 17, iOS 27.2 | Both keyboard styles render, with the quick controls above the keys. Overlay uses zero inset. Screen above applies 0.305 and clears to zero on dismissal. |
| Conventional iPad | The iPadOS 26.5 simulator stalled in CoreLocation data migration on retry. The 27.2 iPad reached boot completion but its first app launch stalled. Neither run produced a keyboard result. |
| Unfolded, both rotations | Awaiting Device Hub posture controls. Confirm the screenshot matches the SDL output size and the centered picture uses the inner app bounds. |
| Horizontal partial fold and return to flat | Awaiting Device Hub posture controls. Check for the fold rectangle or `fold: none` in the unified log, with the SDL inset tracking the upper edge of the fold. |
| Vertical partial fold | Awaiting Device Hub posture controls. Confirm the ordinary layout is retained. |

Build and run the `Amigo` scheme on iPhone Duo in Xcode 27.2. With the
guest active, exercise open, close, rotate, and fold in Device Hub.
Compare the display capture to the `iPadUAE layout: out=` lines in
`Documents/amigo-log.txt`. The fold events are in the simulator unified
log under `iPadUAE fold:`. The keyboard remains user-controlled.
[Device Hub controls](https://developer.apple.com/videos/play/tech-talks/111461/)

Local screenshots, log excerpts, and CPU samples are under
`build/duo-qa/`. The existing Wacom host serial test also passed.
