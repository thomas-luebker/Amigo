# Testing strategy

Build for the affected target after each reviewable change. Exercise the
default AROS configuration on a simulator and compare the screenshot to the
SDL output size in `Documents/amigo-log.txt`. [Duo simulator cases](initiatives/IPHONE_DUO.md)
cover posture and keyboard layout. `scripts/test-wacom-serial.sh` checks
the host-side protocol and `scripts/test-tablet-simulator.sh` exercises
the emulated serial path into a guest program.

For the deterministic WinUAE runner, pin the core revision and machine
configuration. Record the ROM and media hashes, inject input at guest
ticks, and capture raw outputs at selected guest frames. Run the same
fixture twice and compare output hashes before using it as a CI test.
Keep expected output provenance with each fixture and distinguish a
real-hardware capture from a second-emulator capture. Start with one
case before adding more chipsets and CPUs. [vAmiga integration](initiatives/VAMIGA_INTEGRATION.md)
records the reference sources and fixture status.
