# Upstream components

| Component | Reviewed source and license | Role in Amigo |
| --- | --- | --- |
| WinUAE | Pinned at `6ae6fb6b84bb9517e0245a80fc9bdca1a8580dde`, GPLv2 under the [repository license](../LICENSE) | Production emulator. Amigo ships its own Unix/iOS port changes. |
| SDL3 | [Vendored zlib license](../vendor/SDL3/LICENSE.txt) | UIKit window, input, audio and Metal rendering. `patches/sdl3-0002-trust-uiwindow-bounds.patch` supplies the existing view-frame fix. |
| FLAC | [Vendored Xiph license](../vendor/FLAC/COPYING.Xiph) | CHD audio dependency. |
| vAmiga | [Application license](https://github.com/dirkwhoffmann/vAmiga/blob/6691bdd8687f3762bad7cab25feca662964dfb01/LICENSE) is GPL-3.0-or-later. [Core source](https://github.com/dirkwhoffmann/vAmiga/blob/6691bdd8687f3762bad7cab25feca662964dfb01/Core/VAmiga.cpp) and [headless entry point](https://github.com/dirkwhoffmann/vAmiga/blob/6691bdd8687f3762bad7cab25feca662964dfb01/Core/Headless.cpp) carry MPL 2.0 notices. | External emulator reference. The GPLv3 application and GUI source stay outside the GPLv2 product. Any proposed MPL file reuse requires a file-level and dependency review. |
| vAmigaTS | [GPLv3 repository license](https://github.com/dirkwhoffmann/vAmigaTS/blob/119af0adc097a93ce5b6d3bfd30f72efd44f0fa8/LICENSE). Its [README](https://github.com/dirkwhoffmann/vAmigaTS/blob/119af0adc097a93ce5b6d3bfd30f72efd44f0fa8/README.md) credits contributors and records real-Amiga reference images. | External development corpus. Record individual fixture, asset and ROM provenance before redistribution. |
| Moira | [MIT CPU core](https://github.com/dirkwhoffmann/Moira/blob/8668f3d831be3c7c23f50ccbc20e929adcc9eadd/Moira/LICENSE). The [top-level notice](https://github.com/dirkwhoffmann/Moira/blob/8668f3d831be3c7c23f50ccbc20e929adcc9eadd/LICENSE) lists separate third-party licenses for test tools. | Candidate for a standalone CPU comparison. |

The vAmiga Metal renderer and shaders carry GPLv3 notices. They make
scanlines, dot masks, bloom and channel displacement available as visual
references for a future Amigo implementation. Individual fixtures and
vendored dependencies still need review before reuse.
[Metal renderer](https://github.com/dirkwhoffmann/vAmiga/blob/6691bdd8687f3762bad7cab25feca662964dfb01/GUI/Metal/Renderer.swift),
[Metal shaders](https://github.com/dirkwhoffmann/vAmiga/blob/6691bdd8687f3762bad7cab25feca662964dfb01/GUI/Metal/Shaders.metal)

See [distribution notes](LICENSING.md) for the existing App Store context.
