---
type: Implementation Plan
affects:
  - cutefish-session
---

# Dedicated Cutefish Session Implementation Plan

> **For agentic workers:** Execute this plan task by task with the run-plan sub-skill (REQUIRED SUB-SKILL: Use run-plan). Track each step through its `- [ ]` checkbox.

**Goal:** Deliver a measured, reversible VM-only login workflow and a tested optional UTM launcher.

**Architecture:** Keep macOS as the hardware host and use a standard local account for UTM. Validate a manual session before installing a user Login Item; preserve the normal login and emergency exit paths.

**Tech Stack:** macOS on Apple M4, existing UTM/Cutefish ARM64 VM, macOS Bash 3.2, built-in Login Items, UTM's bundled utmctl.

**Spec:** [Approved design](../design.md)

## Global Constraints

- Planning is complete; host execution requires separate user approval.
- Inventory macOS 27.3 as reported, exact build, installed RAM, UTM version/backend, and guest drivers before choosing allocations.
- Never change SIP, FileVault, system daemons, updates, partitions, or automatic login.
- No blanket process killing, privileged launcher, global agent, VM deletion, or automatic force-stop.
- Personal account must be logged out; Fast User Switching is not the low-overhead workflow.
- Preserve a recoverable offline VM original; one writer per disk; private destination owned by the VM account.
- Keep measurements and identifying machine/VM information in ignored `local/`, not committed documentation.
- Use installed-version UTM help/dictionary as the authority; do not assume automation flags.
- No claimed savings until equivalent before/after measurements show a useful benefit.
- This plan's future files below are not created by the planning-only delivery.

## Review Focus

Manual gates cover host-session isolation, disk ownership, and sleep/audio regressions that mocked launcher tests cannot prove.

---

## File map

| Path | Responsibility |
| --- | --- |
| `docs/manual-session.md` | Inventory, baseline, account setup, safe VM copy/import, and manual operation |
| `bin/start-cutefish` | Start one configured stopped VM through supported UTM CLI |
| `tests/start-cutefish.test.sh` | Isolated launcher command-contract tests using fake executables |
| `docs/login-item.md` | Optional per-user login installation, permissions, escape, and uninstall |
| `docs/validation.md` | Matched measurement protocol, device checks, acceptance, and rollback |

Execution roles: implementer, per-task reviewer, whole-plan reviewer. Route roles using the active routing rules; do not infer models from this document.

### Task 1: Prove the manual dedicated-account workflow

**Files:**
- Create: `docs/manual-session.md`

**Interfaces:**
- Consumes: approved design in `docs/design.md`; user-authorized access to the target Mac.
- Produces: manual-session runbook; private `local/inventory.md` recording UTM application path, target VM UUID, observed stopped/running status text, backend, and VM ownership.

**Implementer:** sonnet

- [ ] **Step 1: Document the inventory and baseline protocol**

Documentation/manual-configuration task, exempt from test-first. There are no existing executable tests in this planning repository. Run `sw_vers`, `sysctl -n hw.memsize`, and the installed UTM binary's `utmctl version`, `list`, `help status`, and `help start`. Use the actual application path rather than assuming `/Applications`. Inspect VM CPU/RAM/display/backend settings in UTM and guest Mesa/kernel versions without changing them. Do not expose identifiers in Git. Capture the personal-account baseline using Task 4's specified protocol before any account migration or VM tuning.

- [ ] **Step 2: Prepare the account and preserve the VM**

With explicit operator approval, create a standard local account in System Settings; no Apple Account or optional login items. Shut down Cutefish from inside the guest, quit UTM, and make a recoverable offline copy of the complete VM and all referenced writable disks. Compare source/copy file sizes and checksums while stopped. Use a narrowly permissioned temporary transfer location, copy into the new account's private storage, and remove temporary access after verification. Reconfigure shared-folder bookmarks explicitly; do not grant personal-home access. Do not edit the original in place or share writable disks. Verify sufficient free space before copying.

- [ ] **Step 3: Validate manual operation**

Fully log out of the personal account. In the new account, import/open only the destination VM, verify all writable disk paths resolve to destination copies, and launch manually. Complete Task 4 Step 2's hardware/recovery matrix before enabling any automation, including sleep/wake and Bluetooth input checks. Preserve the current graphics backend; evaluate accelerated VirtIO only if the installed backend and guest drivers support it, record the result, and revert on regression. Enter and leave full-screen and confirm graceful shutdown. Log out and confirm normal personal-account login still works. Record evidence privately. If any gate fails, stop and retain the original workflow. Once verified, remove the original VM's stale UTM registration without deleting its backup; do not allow routine use of diverging copies.

- [ ] **Step 4: Commit the runbook**

Run `git diff --check` and inspect the staged diff for machine details, VM paths, and private measurements; none belong in the commit. Commit only `docs/manual-session.md` with a documentation message.

### Task 2: Implement a fail-closed optional UTM launcher

**Files:**
- Create: `bin/start-cutefish`
- Test: `tests/start-cutefish.test.sh`

**Interfaces:**
- Consumes: Task 1's verified UTM path, UUID, and installed-version status/start command contract.
- Produces: `start-cutefish UTMCTL_PATH VM_UUID`, exiting 0 for an already-running VM or successful start, 2 for invalid arguments/configuration, and 1 for CLI failure or unsafe/unknown VM state.

**Implementer:** sonnet

- [ ] **Step 1: Add failing command-contract tests**

Create a Bash test harness using `mktemp -d` and trap cleanup of that exact test-owned directory. Invoke the launcher using `bash`, so executable-bit differences do not mask behavior. Fake `utmctl` logs arguments and supplies Task 1's exact observed status strings. Assertions must cover: paths containing spaces remain single arguments; a stopped VM yields exactly one start for the same UUID; running yields no start; suspended/unknown/malformed state and status failure yield nonzero and no start; start failure propagates nonzero; missing/non-executable or relative CLI path, empty UUID, and missing/extra arguments yield exit 2. Compare exit codes and logged argument arrays, not just output substrings.

- [ ] **Step 2: Verify red**

Run `bash tests/start-cutefish.test.sh`. Expected: nonzero because `bin/start-cutefish` does not exist. Tests must distinguish this red failure from fixture/setup failures.

- [ ] **Step 3: Implement only the launcher contract**

Use macOS Bash 3.2 with quoted argument arrays, no `eval`, no sourced user configuration, and no shell-profile dependency. Validate exactly two arguments, an executable absolute CLI path, and a nonempty UUID. Query status through the verified installed CLI; start only a recognized stopped state, return success without mutation if already running, and fail closed otherwise. Do not resume suspended state automatically, modify allocation, stop a VM, or retry forever. Do not pretend per-account status is a cross-account disk lock: Task 1's private-copy ownership and the manual one-writer rule remain prerequisites. UI/full-screen behavior is handled in Task 3, not by guessed CLI flags.

- [ ] **Step 4: Verify green**

Run `bash -n bin/start-cutefish tests/start-cutefish.test.sh` and `bash tests/start-cutefish.test.sh`. Expected: both exit 0 and every assertion passes. Then run the launcher against the manually verified VM once while stopped and once while running; verify the second call does not restart or duplicate it.

- [ ] **Step 5: Commit launcher and tests**

Run `git diff --check`, stage only the two task files, and commit the tested behavior. Do not stage private fixtures/inventory.

### Task 3: Add optional user-controlled launch at login

**Files:**
- Create: `docs/login-item.md`

**Interfaces:**
- Consumes: Task 2's `start-cutefish UTMCTL_PATH VM_UUID` contract and Task 1's validated private VM.
- Produces: supported per-user Login Item installation/uninstall instructions; no persistent daemon or elevated service.

**Implementer:** sonnet

- [ ] **Step 1: Write the install and escape instructions**

Documentation/manual-configuration task, exempt from test-first. First confirm the installed UTM version can show the target VM through its supported GUI/automation interface. Document a user-created Shortcuts or Automator application wrapping the absolute launcher path and explicit arguments, installed as an Open at Login item only in the dedicated account. Store its machine-specific arguments outside Git. Explain any macOS Automation consent prompt, refuse blanket permissions, and stop on denial without repeated prompts or restarts.

The wrapper must expose errors visibly, launch only on login, and never log out the user or relaunch UTM after exit. Prefer supported UTM window activation; verify whether full-screen state is restored on this version. If not, document manual Control-Command-F after focusing the VM window. Do not use fragile UI scripting or require Accessibility access just to enter full-screen.

- [ ] **Step 2: Prove login and escape behavior**

Run `bash tests/start-cutefish.test.sh` to retain launcher coverage. With operator approval, install the Login Item and log out/in twice. Expected: one selected VM, no personal user processes left from Fast User Switching, errors visible if CLI/VM unavailable, no login loop, and no launch in the personal account. Test permission denial before enabling unattended use. Confirm leaving full-screen, graceful guest shutdown, quitting UTM, and logging out remain available. Record results privately.

- [ ] **Step 3: Prove uninstall and commit**

Remove the Login Item through System Settings and the user-created wrapper by its exact recorded path. Log out/in: no VM auto-start, no VM data deleted, personal login unaffected. Re-enable only at the user's request. Run `git diff --check` and commit only `docs/login-item.md`.

### Task 4: Verify useful savings and complete the rollback runbook

**Files:**
- Create: `docs/validation.md`

**Interfaces:**
- Consumes: Task 1's personal-account baseline and manual-session inventory; Tasks 2-3's optional launcher workflow.
- Produces: reproducible acceptance/rollback instructions and a private measurement-based accept/reject decision.

**Implementer:** sonnet

- [ ] **Step 1: Specify the matched comparison**

Documentation/operational-verification task, exempt from test-first. Define three runs per account, each with a five-minute settling period, a five-minute guest-idle observation, and the same ten-minute representative Cutefish workload selected and recorded by the operator. Keep VM allocations/image starting state, display resolution, AC/battery state, network workload, host update/indexing conditions, and measurement tools comparable. Capture the personal-account baseline before migration in Task 1; never run both copies concurrently. If that baseline is unavailable, obtain a safe stopped-image comparison first rather than fabricating one.

Record Activity Monitor memory pressure, CPU sampling, `vm_stat` counter deltas, swap-use start/end, and guest workload timing/responsiveness in ignored `local/`. Counters and compressed/cached memory must not be interpreted as free-RAM savings; do not equate lower allocated RAM with useful improvement. Report medians and ranges, plus confounders. Compare normal personal usage against the dedicated session, and optionally a fully quit personal session to separate app savings from account isolation.

- [ ] **Step 2: Exercise the hardware and recovery matrix**

Verify guest internet over host Wi-Fi, DNS/reconnection after Wi-Fi toggle, guest playback through speakers/headphones, Bluetooth keyboard/mouse input if available, resolution/full-screen exit, trackpad, three sleep/wake cycles, graceful guest shutdown, and personal-account return. Guest Bluetooth adapter access is not an acceptance requirement. Record unavailable peripherals as untested, not passing. Test disk ownership and inaccessible personal shared folders. Save work before sleep tests; any corruption or host-device regression blocks rollout.

- [ ] **Step 3: Record decision and rollback**

Accept only if the user finds the measured reduction or responsiveness improvement useful without device/safety regressions. Otherwise uninstall the per-user Login Item and retain the normal macOS workflow; do not escalate to system-service stripping. For rollback, shut down the migrated VM, remove only the known helper/Login Item, preserve its latest disk, and choose explicitly whether to retain migrated data or restore the older offline backup. Re-register only one selected copy after verifying disk paths. Account/data deletion requires separate approval. Record that total host overhead was not eliminated.

- [ ] **Step 4: Verify and commit**

Run `bash -n bin/start-cutefish tests/start-cutefish.test.sh`, `bash tests/start-cutefish.test.sh`, and `git diff --check`; all must exit 0. Check each acceptance item has real evidence or an explicit blocked/untested result. Commit only `docs/validation.md`; private measurement results remain untracked. Do not describe the project as hardware-validated if any required gate is unresolved.
