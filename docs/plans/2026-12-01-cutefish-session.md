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

## Host paths

- Dedicated account: `utm`.
- Dedicated private root: `/Users/utm/Library/Application Support/CutefishSession`.
- Private VM destination: `/Users/utm/Library/Application Support/CutefishSession/VMs`.
- Private launcher: `/Users/utm/Library/Application Support/CutefishSession/bin/start-cutefish`.
- Private evidence: `/Users/utm/Library/Application Support/CutefishSession/evidence`.
- Wrapper app: `/Users/utm/Applications/CutefishSession.app`.
- Temporary transfer location: `/Users/Shared/CutefishSessionTransfer`, mode `700`, time-limited access only to `utm`, removed and deleted after each transfer.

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
| `setup.sh` | Non-destructive macOS/UTM inventory and host preflight for the dedicated workflow |
| `tests/setup.test.sh` | Isolated exit-code, privacy, and read-only setup preflight tests |
| `.gitignore` | Already ignores `local/` and VM disk artifacts |

Execution roles: implementer, per-task reviewer, whole-plan reviewer. Route roles using the active routing rules; do not infer models from this document.

### Task 1: Prove the manual dedicated-account workflow

**Files:**
- Create: `docs/manual-session.md`
- Create: `setup.sh`

**Interfaces:**
- Consumes: approved design in `docs/design.md`; user-authorized access to the target Mac.
- Produces: `docs/manual-session.md`; `setup.sh` for non-destructive inventory/preflight; private `local/inventory.md` with a non-identifying host/UTM/VM summary; `local/baseline/` with personal-account metrics; `/Users/utm/Library/Application Support/CutefishSession/evidence/contract.md` with exact status strings/exit codes; `matrix.md` with pass/fail/untested hardware evidence; private VM ownership/backend evidence.

**Implementer:** sonnet

- [ ] **Step 1: Document the inventory and baseline protocol**

Documentation/manual-configuration task, exempt from test-first. There are no existing executable tests in this planning repository. Run `sw_vers`, `sysctl -n hw.memsize`, and the installed UTM binary's `utmctl version`, `list`, `help status`, and `help start`. Use the actual application path rather than assuming `/Applications`. Inspect VM CPU/RAM/display/backend settings in UTM and guest Mesa/kernel versions without changing them. Do not expose identifiers in Git. Capture the personal-account baseline before account migration or VM tuning using three runs: one five-minute settling period, one five-minute guest-idle observation, and the same operator-selected ten-minute representative Cutefish workload for every run. Write metrics to `local/baseline/` and summary facts to `local/inventory.md`. Record Activity Monitor memory pressure, CPU sampling, `vm_stat` counter deltas, swap-use start/end, guest workload timing/responsiveness, AC/battery state, display resolution, network workload, and host update/indexing state. Preserve the working graphics backend; no VirtIO trial occurs before or during this baseline.

Create `setup.sh` as a macOS Bash 3.2 non-destructive preflight and create `tests/setup.test.sh`. Zero arguments may use installed-app discovery or print prerequisite guidance, never assume `/Applications/UTM.app`; at most one absolute UTM application path is accepted. Exit 2 for extra, relative, or nonexistent arguments; exit 1 for discovery failure, missing `utmctl`, or unavailable `sw_vers`, `sysctl`, or disk inventory. The script runs only read-only inventory commands and `utmctl help` subcommands; it must not run `list`, `status`, or `start`, launch UTM, contact a VM, trigger Automation, create the `utm` account, copy a VM, change settings, or invoke `sudo`. Resolve `local/inventory.md` from the script's repository root, refuse to write if `git check-ignore -q local/inventory.md` does not confirm it is ignored, and write macOS/UTM/VM identifiers only there. It prints no hostname, hardware/VM UUID, VM name/path, UTM path, or other identifying value to stdout.

- [ ] **Step 2: Prepare the account and preserve the VM**

With explicit operator approval, create a standard local account in System Settings; no Apple Account or optional login items. Verify enough free space for the original backup, temporary transfer copy, and destination copy before copying. Shut down Cutefish from inside the guest, quit UTM, and make a recoverable offline copy of the complete VM and all referenced writable disks. Compare source/copy file sizes and checksums while stopped. Use a narrowly permissioned temporary transfer location, copy into the new account's private storage outside the personal home, remove temporary access and delete the temporary transfer copy after destination verification. Reconfigure shared-folder bookmarks explicitly; do not grant personal-home access. Do not edit the original in place or share writable disks.

- [ ] **Step 3: Validate manual operation**

Fully log out of the personal account. In the new account, import/open only the destination VM and verify all writable disk paths resolve to destination copies. Re-capture the destination VM UUID, absolute `utmctl` path, exact stopped/running/suspended status strings, and status/start exit codes into `/Users/utm/Library/Application Support/CutefishSession/evidence/contract.md`. Launch manually and complete the complete hardware/recovery matrix before any automation: guest internet/DNS and reconnection after a Wi-Fi toggle, speakers/headphones, Bluetooth keyboard/mouse if available, resolution/full-screen/trackpad, three sleep/wake cycles, graceful guest shutdown, personal-account return, disk ownership, and inaccessible personal shared folders. Write pass/fail/untested rows to `/Users/utm/Library/Application Support/CutefishSession/evidence/matrix.md`. Save work before sleep tests. Preserve the working backend; after all baseline and manual gates pass, only on a disposable copy with no shared writable disk and enough free space, evaluate accelerated VirtIO if supported, then revert and delete the trial copy on pass or fail. Enter and leave full-screen and confirm graceful shutdown. Log out and confirm normal personal-account login works. Delete `/Users/Shared/CutefishSessionTransfer` and revoke temporary access after verification. If any gate fails, stop and retain the original workflow. Once verified, remove the original VM's stale UTM registration without deleting its backup; do not allow routine use of diverging copies.

- [ ] **Step 4: Verify setup preflight behavior**

Run `bash -n setup.sh tests/setup.test.sh` and `bash tests/setup.test.sh`. The test must assert: zero arguments use discovery or a prerequisite exit 1, extra/relative/nonexistent arguments exit 2, missing `utmctl` exits 1, unavailable prerequisite commands exit 1, read-only commands never include `utmctl list/status/start`, stdout contains no VM UUID/name/path or host identifier, and `local/inventory.md` is written only when `git check-ignore -q local/inventory.md` confirms it is ignored.

- [ ] **Step 5: Commit the runbook**

Run `git diff --check`, `git check-ignore -v local/inventory.md`, and inspect the staged diff for machine details, VM paths, and private measurements; private evidence must remain uncommitted. Commit only `docs/manual-session.md`, `setup.sh`, and `tests/setup.test.sh` with a documentation message.

### Task 2: Implement a fail-closed optional UTM launcher

**Files:**
- Create: `bin/start-cutefish`
- Test: `tests/start-cutefish.test.sh`

**Interfaces:**
- Consumes: Task 1's destination-VM inventory, absolute `utmctl` path, exact status strings, and installed status/start contract.
- Produces: `start-cutefish UTMCTL_PATH VM_UUID`, exiting 0 for an already-running VM or successful start, 2 for invalid arguments/configuration, and 1 for CLI failure or unsafe/unknown VM state; private deployed-launcher path and `/Users/utm/Library/Application Support/CutefishSession/evidence/task2-live.md`.

**Implementer:** sonnet

- [ ] **Step 1: Add failing command-contract tests**

Create a Bash test harness using `mktemp -d` and trap cleanup of that exact test-owned directory. Invoke the launcher using `bash`, so executable-bit differences do not mask behavior. Fake `utmctl` logs arguments and supplies Task 1's exact destination-account observed status strings. Match status by trimming leading/trailing whitespace from stdout and comparing it exactly to the installed-version stopped/running/suspended strings; malformed, unknown, empty, transitional `starting`, or status-execution-failure output yields exit 1 and no start. Hard-code the exact observed strings in the test and launcher as constants so reruns do not read private `local/` inventory. Assertions must cover: paths containing spaces remain single arguments; a stopped VM yields exactly one start for the same UUID and exit 0; running yields no start and exit 0; suspended/unknown/malformed state and status failure yield exit 1 and no start; start failure yields exit 1 and no repeated start; missing/non-executable or relative CLI path, empty UUID, and missing/extra arguments yield exit 2. Compare exit codes and logged argument arrays, not just output substrings.

- [ ] **Step 2: Verify red**

Run `bash tests/start-cutefish.test.sh`. Expected: nonzero because `bin/start-cutefish` does not exist. Tests must distinguish this red failure from fixture/setup failures.

- [ ] **Step 3: Implement only the launcher contract**

Use macOS Bash 3.2 with quoted argument arrays, no `eval`, no sourced user configuration, and no shell-profile dependency. Validate exactly two arguments, an executable absolute CLI path, and a nonempty UUID. Query status through the verified installed CLI; start only a recognized stopped state, return success without mutation if already running, and fail closed otherwise. Do not resume suspended state automatically, modify allocation, stop a VM, or retry forever. Do not pretend per-account status is a cross-account disk lock: Task 1's private-copy ownership and the manual one-writer rule remain prerequisites. UI/full-screen behavior is handled in Task 3, not by guessed CLI flags.

- [ ] **Step 4: Verify green**

Run `bash -n bin/start-cutefish tests/start-cutefish.test.sh` and `bash tests/start-cutefish.test.sh`. Expected: both exit 0 and every assertion passes. Copy only `bin/start-cutefish` through `/Users/Shared/CutefishSessionTransfer` to `/Users/utm/Library/Application Support/CutefishSession/bin/start-cutefish`, set execute mode, and record evidence in `/Users/utm/Library/Application Support/CutefishSession/evidence/task2-live.md`; do not copy the repository or grant personal-home access. If `utmctl` requests Automation, grant only if the prompt names UTM and record/revoke that named grant after live verification; stop and record a denied/broad grant instead. Run the absolute copied launcher once while stopped and once while running; verify the second call does not restart or duplicate it, shut down the guest gracefully and quit UTM, then delete `/Users/Shared/CutefishSessionTransfer` and revoke temporary access.

- [ ] **Step 5: Commit launcher and tests**

Run `git diff --check`, stage only the two task files, and commit the tested behavior. Do not stage private fixtures/inventory.

### Task 3: Add optional user-controlled launch at login

**Files:**
- Create: `docs/login-item.md`

**Interfaces:**
- Consumes: Task 2's `start-cutefish UTMCTL_PATH VM_UUID` contract and Task 1's validated private VM.
- Produces: `docs/login-item.md`, plus `/Users/utm/Library/Application Support/CutefishSession/evidence/task3-login.md` with wrapper path `/Users/utm/Applications/CutefishSession.app`, grant/revoke evidence, and login/escape results; no persistent daemon or elevated service. Task 3 completes and is committed before Task 4 starts.

**Implementer:** sonnet

- [ ] **Step 1: Write the install and escape instructions**

Documentation/manual-configuration task, exempt from test-first. First confirm the installed UTM version can show the target VM through its supported GUI/automation interface. Create one user-created Automator application wrapping the dedicated-account absolute launcher path and explicit arguments. Store its machine-specific arguments outside Git. Document one narrow Automation consent request; refuse blanket permissions and stop on denial. For a denied request, keep the exact wrapper app and do not rebuild it; re-enable only the named app in the dedicated account's System Settings > Privacy & Security > Automation pane, keeping the app identity and code signature unchanged, and remove its Login Item until consent is restored.

The wrapper must expose errors visibly, launch only on login, and never log out the user or relaunch UTM after exit. Prefer supported UTM window activation; verify whether full-screen state is restored on this version. If not, document manual Control-Command-F after focusing the VM window. Do not use fragile UI scripting or require Accessibility access just to enter full-screen.

- [ ] **Step 2: Prove login and escape behavior**

Run `bash tests/start-cutefish.test.sh` to retain launcher coverage. Run `/Users/utm/Applications/CutefishSession.app` once without granting Automation consent and verify it returns visibly without starting the VM or prompting repeatedly. Remove any partial Login Item but keep the exact wrapper app for the re-enable step. With explicit user consent, grant only that app's named UTM permission in System Settings, retain the same app identity, and install it as an Open at Login item only in the dedicated account. Shut down the guest gracefully before every logout. Log out/in twice. Expected: one selected VM, no personal user processes left from Fast User Switching, errors visible if CLI/VM unavailable, no login loop, and no launch in the personal account. Confirm leaving full-screen, graceful guest shutdown, quitting UTM, and logging out remain available. Record results in `/Users/utm/Library/Application Support/CutefishSession/evidence/task3-login.md`.

- [ ] **Step 3: Prove uninstall and commit**

Shut down the guest gracefully and quit UTM before logout. Remove the Login Item through System Settings, revoke only the named wrapper/UTM Automation grant, and delete the user-created wrapper by its exact recorded path. Log out/in and verify no VM auto-start, no VM data deleted, and unaffected personal login. Remove the deployed `start-cutefish` copy after proof or preserve it only in private dedicated-account storage and record the exact path; leave the wrapper uninstalled regardless of Task 4. Re-enable only as a separate explicit user-requested step. Append results to `/Users/utm/Library/Application Support/CutefishSession/evidence/task3-login.md`. Run `git diff --check` and commit only `docs/login-item.md`.

### Task 4: Verify useful savings and complete the rollback runbook

**Files:**
- Create: `docs/validation.md`

**Interfaces:**
- Consumes: Task 1's personal/dedicated-account baseline and manual-session inventory; Task 2's launcher contract.
- Produces: reproducible acceptance/rollback instructions and a private measurement-based accept/reject decision.

**Implementer:** sonnet

- [ ] **Step 1: Specify the matched comparison**

Documentation/operational-verification task, exempt from test-first. Start only after Task 3 has completed and removed the wrapper/Login Item, so measurement runs use no login automation. Use Task 1's protocol: three runs per account, each with a five-minute settling period, a five-minute guest-idle observation, and the same ten-minute representative Cutefish workload selected and recorded by the operator. Start each measured VM run from the exact stopped state used in Task 1, with one cold guest boot per run followed by the settling period; keep VM allocations, starting state, display resolution, AC/battery state, network workload, host update/indexing conditions, and measurement tools comparable. Use the personal-account baseline captured in Task 1; never run both copies concurrently. If that baseline is unavailable, obtain a safe stopped-image comparison first rather than fabricating one.

Record Activity Monitor memory pressure, CPU sampling, `vm_stat` counter deltas, swap-use start/end, and guest workload timing/responsiveness in ignored `local/task4-measurements.md` for personal and dedicated runs; never run this measurement from the personal account's repository or expose dedicated-account evidence to it. Transfer a non-identifying summary through the narrowly permissioned transfer location, delete the transfer copy, and preserve dedicated-account-private raw evidence. Counters and compressed/cached memory must not be interpreted as free-RAM savings; do not equate lower allocated RAM with useful improvement. Report medians and ranges, plus confounders. Compare normal personal usage against the dedicated session. A fully quit personal session is optional; run it only after the original registration is removed and only by starting the selected copy through the dedicated-account private storage.

- [ ] **Step 2: Confirm the dedicated-account matrix**

Read Task 1's completed matrix and report each item as pass, fail, or untested. Do not repeat or redefine a hardware gate here. A DNS, disk-ownership, shared-folder, audio, Bluetooth-input, trackpad, full-screen, sleep/wake, shutdown, or personal-login failure blocks rollout. Record unavailable peripherals as untested, not passing.

- [ ] **Step 3: Record decision and rollback**

Accept only if the user finds the measured reduction or responsiveness improvement useful without device/safety regressions. Task 3 already removed the Login Item and wrapper, so rejection requires no repeated Login Item removal. For rollback, shut down the migrated VM, preserve its latest disk, and choose explicitly whether to retain migrated data or restore the older offline backup. Re-register only one selected copy after verifying disk paths. Account/data deletion requires separate approval. Record that total host overhead was not eliminated. If accepted, re-enable the Login Item only through the separate explicit user-requested step described in Task 3.

- [ ] **Step 4: Verify and commit**

Run `bash -n bin/start-cutefish tests/start-cutefish.test.sh`, `bash tests/start-cutefish.test.sh`, and `git diff --check`; all must exit 0. Check each acceptance item has real evidence or an explicit blocked/untested result. Commit only `docs/validation.md`; private measurement results remain untracked. Do not describe the project as hardware-validated if any required gate is unresolved.
