# vAmiga as a reference

Use WinUAE for the product and run vAmiga independently as a comparison
emulator. Its headless target accepts a script and has smoke and
diagnostic modes. vAmigaTS includes ADFs and real-machine reference
images. Its main Makefile also identifies cases that require manual runs.
[Headless entry point](https://github.com/dirkwhoffmann/vAmiga/blob/6691bdd8687f3762bad7cab25feca662964dfb01/Core/Headless.cpp),
[suite runner](https://github.com/dirkwhoffmann/vAmigaTS/blob/119af0adc097a93ce5b6d3bfd30f72efd44f0fa8/Makefile)

The first comparison should use one OCS fixture with the same chipset,
timing, and ROM hash on both emulators. Record when its output was
captured and compare the raw emulated image before filtering or UI scaling.
Review the fixture source and reference provenance before importing
anything. See the [component review](../UPSTREAM_COMPONENTS.md).

Current status is source review only. The WinUAE deterministic runner,
vAmiga comparison and hardware comparison remain open.
