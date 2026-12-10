# iPhone Duo

Branch `duo-support` starts at `a09511c`. The keyboard performance fix
(`adf3e0a`) can ship independently of the tabletop layout (`33ad7d5`).

## Implementation

- The keyboard publishes measured height changes above half a point. The
  measurement can repeat without invalidating the overlay indefinitely.
- On iOS 27.1 and later, SwiftUI's `GeometryProxy.reservedRegions(kind:)`
  supplies the active division. `onHingeChange` refreshes the query
  on status changes that leave the window size alone.
- Tabletop puts the guest picture above the fold and opens the keyboard
  below it once on entry. Dismissal is respected. Leaving tabletop closes
  a keyboard opened automatically and preserves an explicitly opened one.
  The keyboard and joystick occupy separate rows in the lower pane.
- Book puts the guest picture on the left and the touch keyboard and
  joystick on the right. Folded layouts default to Fit and remember a
  separate Fit or Stretch setting from the ordinary layout.
- `OverlayState.applyPictureInset()` sends the bottom and right insets as
  a pair. The WinUAE presentation area, destination rectangle and pointer
  mapping use the same geometry. The existing SDL3 window-frame fix
  supplies the drawable bounds.

## 0.8.0 verification, 2026-12-09

Build 20261209.1 compiled for the iPhone Duo simulator in Debug and for
iOS devices in unsigned Release with Xcode 27.2. The minimum OS is 17.0.
The fold geometry assertions and Wacom host serial test passed. The
WinUAE patch applied to a clean copy of its pinned source and matched the
built source.

Debug builds on an iOS 27.1 or later simulator can exercise the production
layout using an injected division. With the Debug app installed, use the
same simulator identifier for both commands. Each notification advances
to the next posture in the sequence flat, tabletop, book, then flat.

```sh
SIMCTL_CHILD_AMIGO_SIMULATED_FOLD=flat xcrun simctl launch \
  --terminate-running-process "$DEVICE" de.amiga-imager.uae
xcrun simctl spawn "$DEVICE" notifyutil -p de.amiga-imager.uae.advanceSimulatedFold
```

| Check | Result |
| --- | --- |
| Injected tabletop on Duo and iPad | The keyboard opened automatically. Screenshots show the keyboard and joystick below the hinge in separate rows. The renderer used a bottom inset and Fit. The keyboard could be dismissed while the joystick stayed visible. |
| Injected book on Duo and iPad | The renderer used a right inset and Fit. The automatically opened tabletop keyboard closed on entry to book. After opening it manually, both input controls stayed on the right. |
| Return to flat | Both insets cleared, the original picture mode returned, and the manually opened keyboard stayed visible. |
| Conventional iPhone and iPad | Both ran 0.8.0. Screen above applied and cleared its inset on iPhone opening and dismissal. The iPad showed and dismissed its normal overlay keyboard. |
| Native Duo hinge and outer-to-inner framebuffer resize | Still requires a Device Hub run. Injected divisions verify app layout and renderer behavior on the current display. |

Screenshots and SDL geometry logs are in `build/duo-08-qa/`.

### Initial Duo results before 0.8.0

| Check | Result |
| --- | --- |
| Folded Duo, outer display | Final build shows the AROS boot animation. SDL reports a 1398 × 2034 output, matching the active display. |
| Keyboard performance, folded Duo | Median app CPU with the keyboard open fell from 103.1% to 17.2% in the short simulator sample. The quick controls visibly clear the keyboard. [Measurement](../PERFORMANCE_BASELINE.md) |
| Conventional iPhone 17, iOS 27.2 | Both keyboard styles render, with the quick controls above the keys. Overlay uses zero inset. Screen above applies 0.305 and clears to zero on dismissal. |
| Conventional iPad | The iPadOS 26.5 simulator stalled in CoreLocation data migration on retry. The 27.2 iPad reached boot completion but its first app launch stalled. Neither run produced a keyboard result. |
| Unfolded, both rotations | Awaiting Device Hub posture controls. Confirm the screenshot matches the SDL output size and the centered picture uses the inner app bounds. |
| Horizontal partial fold and return to flat | Awaiting Device Hub posture controls. Check for the fold rectangle or `fold: none` in the unified log, with the SDL inset tracking the upper edge of the fold. |
| Vertical partial fold | Dedicated book support was added for 0.8.0. |

Build and run the `Amigo` scheme on iPhone Duo in Xcode 27.2. With the
guest active, exercise open, close, rotate, and fold in Device Hub.
Compare the display capture to the `iPadUAE layout: out=` lines in
`Documents/amigo-log.txt`. The fold events are in the simulator unified
log under `iPadUAE fold:`.
[Device Hub controls](https://developer.apple.com/videos/play/tech-talks/111461/)

Local screenshots, log excerpts, and CPU samples are under
`build/duo-qa/`. The existing Wacom host serial test also passed.
