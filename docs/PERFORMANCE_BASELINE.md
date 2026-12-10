# Performance baseline

## iPhone Duo keyboard, 2026-12-09

Apple M1 Max, Xcode 27.2, iOS 27.2 Duo simulator, outer display, stock
AROS boot animation, Amigo Debug build. With the app settled in each
state, sample process CPU with `top -l 8 -s 1 -pid PID -stats pid,cpu,mem`.
Discard the initial sample and take the median of seven readings.

| Revision | Keyboard hidden | Keyboard shown |
| --- | ---: | ---: |
| `a09511c` | 22.6% | 103.1% |
| `adf3e0a` | 34.0% | 17.2% |

The baseline shows sustained CPU above one full core with the keyboard
open. That increase was absent with the height-publication guard. Host
load varied during these short runs. Treat this as evidence of the
keyboard regression and its fix, with repeat samples needed for a
numerical performance gate.

See [device and guest measurements](PERFORMANCE-2026-08-23.md) for the
prior interpreter and MMU baselines. Use Release builds and fixed guest
workloads for future CPU, GPU, memory, audio, power and frame pacing
comparisons.
