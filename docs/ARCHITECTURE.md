# Amigo architecture

- **Production engine.** The app links a pinned WinUAE Unix-port core built
  without JIT. `scripts/build-ios-core.sh` builds the static library. Keep
  portable WinUAE changes in `patches/` and app-specific bridge code in
  `core-ios/` or `app/Sources/`.
- **Video and input.** SDL3 owns the UIKit lifecycle and emulator window.
  WinUAE computes the destination rectangle for the guest framebuffer.
  Touch and tablet coordinates use that rectangle to map into the guest.
- **Native controls.** A passthrough UIKit window hosts SwiftUI. Its
  interactive areas intercept overlay touches. Other touches reach SDL.
  The keyboard and fold layouts share a presentation-inset bridge.
  The renderer uses bottom and right insets to size the guest picture
  and map pointer coordinates to it.
- **Machine data.** The Swift app owns machine configurations, media
  selection, save states, and the iCloud and Amiga Imager handoffs.
  WinUAE runs the selected machine with the media the user supplies.

See [upstream components](UPSTREAM_COMPONENTS.md) for ownership and
integration boundaries.
