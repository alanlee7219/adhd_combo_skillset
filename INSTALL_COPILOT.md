# Install in VS Code Copilot from a local copy

Open the root of this checkout or an approved, extracted ZIP in VS Code. You should see `scripts/`, `copilot/` and `skills/`. Everything needed to copy the files is local. No GitHub access, extra extension, package, administrator account or second AI service is required. Copilot itself still needs the company's normal service access. Some unrelated skills have optional tools or online workflows. Installing the library does not run them.

**Choose your scope.** The library contains 56 installable skills. The default copies them to your personal `~/.copilot/skills/` folder, including `/progress` for an on-demand chat summary. The PowerShell switch `-WithProgressPulse` also installs personal hooks across workspaces. It is optional and intended for local Windows desktop sessions with the **Copilot** session target. Confirm your company permits personal hooks, PowerShell, background processes, status files and notifications before using it. Review what the files do. Personal hooks are broader than trusted project hooks and can apply in other compatible clients. Never use them to work around restrictions.

## 1. Paste into VS Code Copilot

Select the Copilot session target with agent tools, open the downloaded folder, then paste the following if the company permits Pulse. For skills only, remove `-WithProgressPulse` from all three commands. If you cannot verify that hooks are allowed, choose skills only.

```text
Install this local skill library for my personal VS Code Copilot profile.
Use only the open repository. Do not browse, fetch dependencies, change policy,
enable disabled features, trust a folder for me, or run the installed skills.
Confirm the local Windows desktop and personal scope. Follow company restrictions.
Inspect scripts/install-skills.ps1, scripts/verify-install.ps1,
scripts/progress-pulse-files.ps1 and copilot/progress-pulse/ before running.
Stop if the platform, permissions or files are unsuitable. For any existing
unrelated hook at a destination with the same name, stop and report the conflict.
From the checkout root run these one at a time. Respect normal tool approvals.

powershell.exe -NoProfile -File .\scripts\install-skills.ps1 -WithProgressPulse -DryRun
powershell.exe -NoProfile -File .\scripts\install-skills.ps1 -WithProgressPulse
powershell.exe -NoProfile -File .\scripts\verify-install.ps1 -WithProgressPulse

Stop on any nonzero exit. Keep backups, unrelated skills and existing settings.
Report the count of installable skills (expected 56), added, updated, unchanged,
the verifier RESULT and any warnings. Distinguish file verification from real
hook delivery. Give me the short test from section 3 of INSTALL_COPILOT.md.
```

If the agent cannot run terminal commands but you may run them, use the same three commands in the integrated PowerShell terminal. If scripts are prohibited, follow section 5. Do not change execution policy or remove Windows security markings. Ask IT for an approved signed copy if required.

## 2. What gets installed

| Personal path under `~/.copilot/` | Purpose |
|---|---|
| `skills/<name>/SKILL.md` and siblings | One directory per skill. Only direct children of the source `skills/` with a root SKILL.md count. The commander-loop-pack resource directory is skipped. |
| `hooks/progress-pulse.json` | Five Windows command hooks generated with an absolute quoted script path for this profile. Do not copy the template verbatim. |
| `hooks/progress-pulse.ps1` | Event entry point and independent local worker. |
| `hooks/commander-watch.ps1` | Per-order checkpoints, recovery limits and fixed hook advice. |
| `hooks/progress-format.ps1` | JSON validation, ETA, formatting and Windows toast helper. |
| `instructions/progress-pulse.instructions.md` | Guidance for checkpoints, scoped to all file patterns. Context and permissions can limit when it applies. |
| `progress-pulse/<session key>/` | Created at runtime. Contains the status file, log, locks and active marker. The key is derived from the session ID. |

Only the skills are installed by default. The five additional files require the switch. A custom `COPILOT_HOME` pointing elsewhere is unsupported. Never install both the earlier project hook and the personal hook. Check for duplicates via `/hooks`. Moving to a different profile requires rerunning setup there.

The timer is local. This code has no network calls, tokens, scheduled tasks or remote notifications. It reads the hook payload but does not log raw prompts, tool inputs or working directories. Checkpoints and logs **can contain sensitive text**. They persist locally and Windows might display them on the lock screen. Follow retention rules. To suppress toast attempts, create an empty `~/.copilot/progress-pulse/log-only.flag` file. This does not stop local logging. Do not enable Pulse where those files are prohibited.

## 3. Short test on the company computer

Use a permitted, non-sensitive local workspace. Start a **new Copilot session** after installation. Check Chat → Open Customizations → Skills for `progress`, Instructions for the Pulse file and Hooks for the five user events. The file verifier cannot check these screens. Use only one active test chat.

1. In the integrated PowerShell terminal create a temporary ten-second flag before submitting the test task.

   ```powershell
   $pulse = Join-Path $HOME '.copilot\progress-pulse'
   New-Item -ItemType Directory -Force -Path $pulse | Out-Null
   New-Item -ItemType File -Path "$pulse\test-10s.flag"
   ```

2. In a new Copilot chat paste this request.

   ```text
   Test Progress Pulse using your hook-supplied session path only. If missing or
   denied, say so and stop. Write a working checkpoint using the Pulse schema
   with current timestamps, done ["setup"], pending ["wait"], current "timer test",
   ETA 0 to 1 minute based on a 25-second wait. Run Start-Sleep -Seconds 25
   once in the foreground. Then mark it done with pending [] and tell me
   the session key. Do not edit the project or send anything externally.
   ```

3. Remove the flag even if the test failed. View the latest log in the same terminal.

   ```powershell
   Remove-Item -LiteralPath "$pulse\test-10s.flag" -ErrorAction SilentlyContinue
   Get-ChildItem -LiteralPath $pulse -Filter updates.log -Recurse |
     Sort-Object LastWriteTime -Descending | Select-Object -First 1 |
     ForEach-Object { Get-Content -LiteralPath $_.FullName -Encoding UTF8 -Tail 12 }
   ```

Expect a session event, `START interval=10s`, a `PULSE` with setup, wait and a finish window during the wait, then `FINAL done`. Check the key and timestamps to exclude an old log. The next newly started worker uses 300 seconds. Type `/progress` to test chat separately. Actual five-minute delivery needs a task that remains active longer than five minutes.

| Observation | Check |
|---|---|
| No user hook or session log | Check the session target, personal folder, user/enterprise restrictions, normal script permissions and `hook-errors.log` under the Pulse folder. Hooks are in preview. |
| Event but no START after a prompt | Check userPromptSubmitted, allowed child processes and signed script rules. Do not weaken controls. |
| Pulse has no status | Check whether the hook supplied the session path, file instructions loaded and Copilot could write outside the workspace. If denied, use chat only. |
| Log works but no notification | Check Windows notification settings, focus mode and PowerShell app registration. A successful API call cannot prove display. |
| Stale or unknown ETA | No reliable recent checkpoint. Review the actual command or task before acting. |

### Commander smoke test

Run `powershell.exe -NoProfile -File .\tests\progress-pulse\commander.tests.ps1` for a fast offline simulation in a temporary file. For live delivery start a fresh Copilot chat, confirm sessionStart, userPromptSubmitted, postToolUse, agentStop and sessionEnd in /hooks, then paste this in a permitted sandbox.

```text
/commander-loop Smoke test only. Use commander-watch.md with the real Pulse
session key. No delegation or project edits. Start w01 r1, then simulate two
identical test errors with signature 101 using the checkpoint helper. Do not
run a failing test. Read the result of one harmless tool and report whether
postToolUse supplied additionalContext beyond the helper output. Check w01,
expect WARN test, then Hold. Do not retry or restart. If unavailable say so.
```

Check hook diagnostics for delivery on the second error command or next successful tool. The helper prints advice independently. A WARN alone cannot prove context injection. To check real timing, use a separate permitted turn with a registered 10-minute quiet slot and no further beats for that slot. Keep the turn active through the first eligible scan (up to 20 minutes), then check updates.log for `Commander check`. End the test with Hold. The short Pulse flag does not change the 600-second check.

## 4. Timing and accuracy

`sessionStart` supplies the per-session path. An initial prompt or `userPromptSubmitted` activates the timer. A later prompt can restart it. A blank tab alone does not start reminders. Each active session has an independent worker. It reads the last checkpoint and targets a five-minute interval while the computer is awake. It skips missed intervals after a pause. Local logs have the full summary. Notifications may truncate it.

The worker checks for a fresh done or blocked record about every two seconds and stops on either, on `agentStop` (turn ended), `sessionEnd`, or after 12 hours. A turn ending does not prove success. A background job can outlive a turn. A crash or missed termination can leave reminders until the cap. To stop a specific worker manually, remove only its `active.txt` after confirming the session key. Never terminate arbitrary PowerShell processes.

The timer cannot inspect private model reasoning, force file writes, verify project output or inject scheduled chat messages. An ETA uses the reported update time and evidence. The worker flags ten-minute-old working records, invalidates expired estimates and reports missing or malformed status. A stale checkpoint does not prove a job failed.

### Commander-loop only

[Checkpoint protocol and retry playbook](skills/commander-loop/commander-watch.md). The shared watcher checks registered slots in commander.json alongside status.json. An alert prefixes the usual log and optional toast. There is no process discovery, raw output capture, forced turn or cancellation. Only the active turn is watched. The existing generic status warning can still indicate stale reporting during a legitimate long step.

The [VS Code Copilot target](https://code.visualstudio.com/docs/agent-customization/hooks) uses the [GitHub hook lifecycle and output schema](https://docs.github.com/en/copilot/reference/hooks-reference#posttooluse-output). There is no periodic event or in-flight tool injection in that interface. A new personal postToolUse command runs after successful tools, including outside commander-loop, adding PowerShell startup overhead. It receives tool input and result locally, discards their content and returns {} unless a matching active session has pending root advice. It skips subagent events identified by agentId. Each stage is offered once, without a delivery guarantee. Workers get the protocol through [delegation](https://code.visualstudio.com/docs/agents/run/subagents) and read their own Check at safe boundaries. A permanently hung tool can prevent all in-chat recovery. Inspect the log and use normal supervised controls if needed. If policy forbids this access, omit the switch and disable any previous Pulse installation as below.

## 5. Skills only and project scope

- Windows without hooks but with permitted scripts — run the commands in section 1 without the switch. This does not remove earlier Pulse hooks.
- When scripts are blocked and file copying is allowed, copy the complete `skills/progress/` directory into `~/.copilot/skills/progress/`, with SKILL.md directly inside. Repeat for other approved skills. Back up changed folders first and leave unrelated folders alone. Use `/progress` in a new session. If skills are disabled, ask for a summary in ordinary chat.
- macOS or Linux skills only — run `sh scripts/install-skills.sh` and `sh scripts/verify-install.sh` from the root. Windows notifications do not apply to remote hosts, WSL or web sessions.
- Project only — use `powershell.exe -NoProfile -File .\scripts\install-skills.ps1 -Project C:\work\demo -WithInstructions` or `sh scripts/install-skills.sh --project /path/to/project --with-instructions`. This installs project skills in `.github/skills/` and merges the core block into `.github/copilot-instructions.md`. It is separate from Pulse. Use `-Project` or `--project` with the verifier too. Avoid duplicate scopes.
- Personal core guidance is separate. If desired and permitted, merge the block from `copilot/copilot-instructions.snippet.md` into `~/.copilot/copilot-instructions.md`. Keep existing instructions.

## 6. Verify, update or remove

Run the same verifier as in section 1 with the same options. For project duplicates add `-Workspace C:\work\demo` or `--workspace /path/to/project`. Check the final `RESULT` and review warnings. Version checks for basic skills do not establish support for the current Copilot session target or hooks.

After pulling an approved update or extracting a fresh copy, rerun section 1. Missing skills are added. Changed folders are backed up under `~/.copilot/skills-backup/<timestamp>/` before replacement. Current skills and unrelated folders are left alone. Pulse files are compared individually and backed up under the same timestamp. The switch is personal only. `-Check` reports pending changes with exit 1. `-DryRun` previews without writing. Skills also support `-Target`, `-Only` and `-Exclude`. See script help for other options.

To disable Pulse, move only its JSON out of the hooks directory, finish existing tasks and start a fresh session. Stop any remaining workers as described in section 4. Move the three Pulse scripts and the modular Pulse instruction out of the scanned folders. Restore any previous same-name files from backup. Retain or remove the Pulse data according to company policy. The slash skill can stay installed independently.

[Hook documentation](https://code.visualstudio.com/docs/agent-customization/hooks) · [Hook schema](https://docs.github.com/en/copilot/reference/hooks-reference) · [Instruction paths](https://code.visualstudio.com/docs/agents/reference/custom-instructions-reference) · [Skill paths](https://code.visualstudio.com/docs/agents/reference/agent-skills-reference) · [Changes and developer tests](copilot/progress-pulse/CHANGELOG.md)
