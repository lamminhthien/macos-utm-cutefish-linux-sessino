# Dedicated Cutefish Session Design

Approved in conversation on 2026-12-01.

## Intent

Reduce avoidable macOS overhead while running an existing Cutefish ARM64 VM
in UTM on a MacBook Air M4. The user reports macOS 27.3; its exact installed
version/build, RAM capacity, UTM version, backend, and VM configuration have
not yet been inspected.

## Scope and experience

Use a dedicated standard local macOS account. Fully log out of the personal
account before using it. Open the selected VM in UTM, then enter full-screen.
Prefer built-in per-user mechanisms and retain an obvious route back to the
normal Mac login screen. Add launch automation only after manual validation.

The current deliverable is this local planning repository, not system setup.
Later implementation delivers a tested, optional launcher and operator
runbooks, without silently modifying the host.

## Approaches

| Approach | Trade-off | Decision |
| --- | --- | --- |
| Dedicated local VM account | Account switching requires logout; fewer personal processes | Selected by user |
| Focus mode in existing account | Easier switching; personal agents remain | Rejected |
| Native Linux | Removes running macOS overhead; required M4 support incomplete | Not viable for this scope |

## Constraints

- macOS kernel, launchd, WindowServer, networking, audio, Bluetooth, storage,
  power, and security services remain; no promise of zero background apps.
- Keep FileVault and normal authentication. Do not enable automatic login,
  disable SIP, remove system daemons, weaken updates, or install a custom OS.
- No personal Apple Account/cloud syncing or optional login items in the VM
  account. Do not mass-disable third-party machine-wide agents.
- Preserve the original VM offline before copying/importing it into storage
  owned by the VM account; explicitly inspect external disk references and
  shared folders. No broad access to the personal home directory.
- Never let two instances write the same disk. Prefer a private copy and
  remove the stale original registration after successful verification,
  without deleting the preserved backup.
- Host Wi-Fi supplies guest virtual networking. Bluetooth keyboard/mouse
  normally feed the guest through macOS/UTM input. Direct guest Bluetooth,
  Wi-Fi adapter access, and Apple GPU passthrough are not promised.
- Preserve the working backend first. Evaluate VirtIO acceleration only if
  the installed UTM backend and guest drivers support it; retain rollback.
- Never force-stop a VM or terminate personal apps automatically.

## Validation and rollback

Inventory first. Compare the personal account and dedicated account using
the same VM configuration, workload, power source, display settings, settling
interval, and observation windows. Record memory pressure, swap deltas, host
CPU, guest responsiveness, and workload completion, not just free RAM.
No numerical savings target is asserted before measurement.

Verify display/full-screen, guest network, audio, Bluetooth input, sleep/wake,
graceful shutdown, and return to the personal account. A hardware or safety
regression blocks automation. If comparable measurements do not show a useful
benefit, retain the normal workflow rather than expanding into risky tuning.

Rollback removes only this project's per-user login item/helper after the VM
is shut down; the account and VM data remain until separately approved for
removal. Restore original VM registration/configuration only after ensuring
the migrated instance is stopped. Never overwrite newer guest data silently.

## Builder's latitude

Builder proposals, not user-specified requirements: repository name
`cutefish-session`, Bash for a minimal optional launcher, a normal user Login
Item rather than a persistent daemon, and manual full-screen fallback.
Inventory determines allocations; the implementation must record choices
and their measured effects. Do not replace UTM with raw QEMU in this project.
