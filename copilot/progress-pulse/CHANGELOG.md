# Progress Pulse integration

## 2027-01-02 · Commander-loop checks

- Extended the existing personal switch and watcher with ten-minute scans. Added one helper, a root postToolUse context hook, packet instructions, slot and turn fencing, and the Windows smoke test. No new service.
- The worker protocol distinguishes heartbeat, verified progress, expected quiet work, live registered processes, repeated errors and authorization stops. The commander controls recovery. No automatic process termination.
- Rerun install and verify with -WithProgressPulse, then start a fresh chat. Review the new per-tool hook before enabling it.

## Changes from the standalone prototype

- The offline PowerShell installer and verifier accept `-WithProgressPulse` at personal scope. Both resolve the same absolute, quoted command from the checked-in JSON template. Preview, check, backups and file verification include the optional files. The JSON activates last. Existing defaults remain skills only.
- Added `skills/progress/SKILL.md`. Both operating system installers enumerate the 56 skill directories automatically. The user-level instructions use the supported modular filename. The original project core stays in `.github/copilot-instructions.md`. The guide uses local files and VS Code Copilot alone.
- Removed execution policy overrides from the offline guide and PowerShell examples. Improved literal path handling, UTF-8 reads, project instruction merges, hidden-file checks and workspace duplicate detection.
- The entry point also runs the worker in a separate process. A shared formatter handles the status schema and toast. The command never executes a script from the event's working directory. A single quoted argument string protects worker paths with spaces.
- Session start gives Copilot its own checkpoint path through additionalContext. Prompt submission activates or resumes monitoring. A turn ending can stop the worker without waiting for the chat window to close. An unconfirmed turn end never declares success.
- A hashed identifier replaces lossy filename substitutions. One exclusive worker lock per session replaces the shared PID file and session count. Old PID values and abandoned lock files have no authority. Unidentified end events cannot unregister someone else. Only one final JSON object goes to hook stdout. Failures inside the entry point log a type and line number without recording the prompt.
- A checkpoint predating the current run cannot stop the next task. Missing, malformed, partial, oversized and inconsistent records produce unknown status. Nullable lists do not become invented completions. ETA requires ordered nonnegative whole minutes and a basis. Absolute local finish windows stop sliding forward. Expired or stale estimates are withdrawn.
- Warnings and blockers precede long details. The log includes task names and a timestamp. XML metacharacters are escaped and control characters removed. The timer uses fixed deadlines and skips missed ticks. Turn end, session end, fresh terminal status and the time limit provide independent stop conditions.
- Removed the Git count. It included unrelated changes, could claim zero when Git failed and could delay the timer. Removed the old test that started two workers. Section 3 of the guide tests the actual installed hooks with a temporary flag.

## Reproduce the checks

From the repository root, using PowerShell for the first command. The optional developer integration tests require Python 3.9+ and pwsh on Linux. Neither is needed on the company computer.

```text
pwsh -NoProfile -File tests/progress-pulse/commander.tests.ps1
pwsh -NoProfile -File tests/progress-pulse/format.tests.ps1
python3 tests/progress-pulse/integration.py
python3 tests/progress-pulse/install.py
sh tests/test-hooks.sh
python3 tests/test_add_to_repo.py
```

The tests generate temporary data and hook events. They exercise PowerShell logic, concurrent processes, actual files, the generated commands, shell installer compatibility and setup drift. They cannot prove Windows PowerShell 5.1 compatibility, native notification display, enterprise approval or VS Code event delivery. Use the [local acceptance test](../../INSTALL_COPILOT.md) on the intended host.
