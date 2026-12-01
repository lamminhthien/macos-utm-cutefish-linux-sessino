# Cutefish Session

A plan for a lower-overhead, UTM-focused macOS login session on an M4
MacBook Air. This is **not** a replacement boot OS or a drivers-only macOS.

**Status: planning only.** No account, VM, service, or login automation has
been created or changed. No resource savings have been measured.

## Intended experience

1. Shut down the VM gracefully and log out of the personal macOS account.
2. Log into a dedicated standard local account, without personal cloud sync
   or optional login items.
3. Launch the existing ARM64 Cutefish VM in UTM and enter full-screen.
4. Shut down Cutefish, log out, and return to the personal account.

Do not use Fast User Switching for the low-overhead session: it leaves the
other user's processes running. Essential macOS services and WindowServer
remain. macOS handles physical Wi-Fi, Bluetooth, audio, and power management;
the guest normally uses virtual networking and audio, not those raw devices.

## Documents

- [Approved design](docs/design.md)
- [Implementation plan](docs/plans/2026-12-01-cutefish-session.md)
- [Rendered plan](docs/plans/2026-12-01-cutefish-session.html)

The plan starts with measurement and manual setup, then adds a small,
optional per-user launcher only after the manual session works. RAM and CPU
allocations depend on the machine inventory, not guesses.

Keep VM images, account details, process inventories, and measurements out
of Git; use the ignored `local/` directory. This repository is local only.

## Safety boundaries

No SIP changes, system-daemon disabling, automatic login, disk repartitioning,
global service tuning, or forced application termination. Preserve an offline,
recoverable VM original before migration. Never open the same writable VM
disk from two accounts or two VM instances.

## Sources

Live documentation consulted on 2026-12-01; recheck against installed versions:

- [UTM display and guest GPU acceleration](https://docs.getutm.app/settings-qemu/devices/display/)
- [UTM automation and utmctl](https://docs.getutm.app/scripting/scripting/)
- [Asahi M4 hardware support](https://asahilinux.org/docs/platform/feature-support/m4/)

VirtIO is not Apple GPU passthrough. UTM documents experimental accelerated
Linux graphics dependent on backend and guest drivers. Asahi's M4 table
currently does not provide the GPU, audio, sleep, and installer support
needed for the native-Linux alternative.
