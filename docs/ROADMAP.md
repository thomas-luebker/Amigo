# Amigo roadmap

| Priority | Work | Current evidence and next milestone |
| --- | --- | --- |
| P0 | Duo and adaptive layout | 0.8.0 adds automatic tabletop keyboard display, simultaneous keyboard and joystick, and a separate book layout. See the [Duo initiative](initiatives/IPHONE_DUO.md) for simulator evidence and the Device Hub checks. |
| P0 | Emulation quality | Keep WinUAE in production. Use the [source review](UPSTREAM_COMPONENTS.md) to select a vAmigaTS reference case and run it repeatedly through a deterministic WinUAE runner before broadening coverage. |
| P0 | Performance | The [baseline](PERFORMANCE_BASELINE.md) includes the measured keyboard regression. Add repeatable interpreter, rendering, audio, frame pacing, memory and power workloads before setting gates. |
| P1 | Apple-native graphics and input | Evaluate CRT techniques, Metal rendering, controllers, adaptive input, portable machine packages, Amiga Imager integration, and native tvOS and visionOS. |
| P2 | Developer functionality | Expose hardware inspection, debugging and scripting, then evaluate AmiMCP and AmiAgent against the same interfaces. |
| P3 | Alternative components | Compare Moira and WinUAE under identical CPU workloads with correctness checks. |

[Backlog](BACKLOG.md) keeps the feature- and bug-level history.
