# Commander Loop — Pilot Draft

Drafted 2026-12-16 at Alan's approval, modelled on Lauren Tan's Grok Bot workflow (bot as manager, trust pyramid, verification first) adapted to Alan's commander/verifier setup. Revised the same day for portability and model selection (`CHANGELOG.md`). **Installed 2026-12-16** (Muse, all 9 OpenMausBot bots, this repo); pilot metrics still running.

## Contents

- `commander-loop/` — router skill: classify, packet, dispatch, loop budget, escalation. Beside its `SKILL.md`: `model-selection.md` (which model fills each role), `job-packet.md`, `escalation-bundle.md`.
- `verifier-gate/` — evidence-based PASS/FAIL with blocker taxonomy and waivers. Beside its `SKILL.md`: `verifier-report.md`.
- `correction-to-structure/` — repeated corrections land at the strongest layer.
- `AGENTS.md` — the loop's rules as one always-on block, for tools that load instructions rather than skills.
- `adapters/` — `muse-instructions.md` (Muse's standing instructions), `gpt-custom-instructions.md` (ChatGPT).
- `metrics.csv` — pilot run log.
- `CHANGELOG.md` — what the fine-tune changed, and `brief.md`, the brief it answers.

Each skill folder is self-contained: copy the folder and the files its `SKILL.md` points to come with it. The one pointer that stays behind is the pilot's `metrics.csv`. The three skills name each other, so install them together.

## Install

Muse, OpenMausBot, and GitHub rows were run on 2026-12-16; other tools on demand.

| Tool | Loads | Where it goes |
|---|---|---|
| Muse | Skills folder + standing instructions | Each skill folder → `workspace/custom-skills/<name>/` in the Muse home; Muse reads `skill.yaml`. The block in `adapters/muse-instructions.md` → Muse's standing instructions (`AGENTS.md` in the Muse home). |
| OpenMausBot, per bot | Per-bot skills | Bot Settings > Skills: import each skill folder from GitHub, where the bots' other skills come from (`adhd_combo_skillset/skills/<name>`), then enable it — imports arrive disabled. Add a line naming the bot's skill to its role prompt. |
| Devin | Skills + `AGENTS.md` | Skill folders → `~/.config/devin/skills/` (every project) or `<repo>/.devin/skills/`. The `AGENTS.md` block → the repo's `AGENTS.md`, or `~/.config/devin/AGENTS.md`. |
| Codex | Skills + `AGENTS.md` | Skill folders → `~/.agents/skills/` or `<repo>/.agents/skills/` (Alan's current Codex skills sit in `~/.codex/skills/`). The `AGENTS.md` block → the repo's `AGENTS.md`, or `~/.codex/AGENTS.md`. |
| Claude Code | Skills | Skill folders → `~/.claude/skills/` or `<repo>/.claude/skills/`. |
| Copilot | Instructions file + skills | The `AGENTS.md` block → `.github/copilot-instructions.md`, inside its first 4,000 characters — all that Copilot code review reads. Skill folders → `<repo>/.github/skills/` or `~/.copilot/skills/`. |
| ChatGPT | Custom instructions, or a Project | The block in `adapters/gpt-custom-instructions.md` → Settings → Personalization → Custom instructions, or a Project's instructions with the files that adapter lists. |

- **Copying.** `cp -r commander-loop verifier-gate correction-to-structure <skills dir>/`. `gh skill install . --from-local --all --dir <skills dir>` does the same; it is a preview command, tried here into a scratch directory only, and it adds its source path to the copy's frontmatter.
- **`AGENTS.md` is always-on wherever it lands.** At the root of a plugin repo such as adhd_combo_skillset, Devin loads it in every session that uses the plugin. Put the block only where the loop should run.
- **One copy, several tools.** `~/.agents/skills/` is read by Codex, Copilot, and Devin. Devin also reads `~/.claude/skills/` and `~/.codex/skills/`, and lists a skill once per place it finds it.
- **Muse.** The folder and the `skill.yaml` fields are reported, not official: they come from third-party write-ups (Kata's agent docs, 2026-12-11; codeintel PR #3), and nothing here was tried on Muse. With `include_in_prompt: false` Muse opens a skill when it is named, which is what the standing-instructions block does; `true` lists the skill in every conversation instead. If Muse trips on the `---` frontmatter, strip it from Muse's copy only.
- **OpenMausBot.** Read from its 0.1.165 server code and the bots' skill manifests on the VM, not tried in the app. An imported skill is locked by hash: edit the installed copy and it drops out until re-imported. A bot's prompt lists its enabled skills alphabetically until 30 skills or 4,000 bytes. Simulated on today's manifests: the six bots with 52 skills would list `commander-loop` with 13 bytes to spare and lose `defuddle`; the three Devin bots would list `commander-loop` and `correction-to-structure` and lose `muse-staff` and `obsidian-bases`; no bot would list `verifier-gate`. So name the skill in the role prompt and in each dispatch, or enable fewer skills per bot.
- **Limits.** ChatGPT custom instructions: 1,500 characters on Free and Go, 5,000 on paid plans (OpenAI Help Center, read 2026-12-16). Folder paths: each vendor's docs, read the same day; Claude Code's are where Alan's skills already sit.

## Portability flags

Instructions from the draft that worked in one place only, and the portable form each now has.

| Instruction | Works only | Portable form |
|---|---|---|
| A skill fires from its "Use when…" description | Where descriptions stay in context: Claude Code, Codex, Copilot, Devin — not Muse, ChatGPT, or an OpenMausBot bot past its index | Name the skill in standing instructions and in the dispatch message (`AGENTS.md`, both adapters, `commander-loop` steps 3–4). |
| Pointers to `templates/…` at the pack root | In a full checkout of the pack | Each template sits beside the `SKILL.md` that uses it. |
| "Orchestrator (Muse)", a commander route with model names | In Alan's setup, on one day | Roles are tool-neutral; who fills them is dated state in `model-selection.md`. |
| "Model selector verified on screen" | Where a selector UI exists | Evidence of the model that ran — selector screenshot, CLI flag or status line, session record — or "model unverified". |
| 「工作」tab, thinking XHigh, "keep the browser window open" | On the ChatGPT seat, driven through a browser | Seat settings sit in the Availability table; the rule is "stop that run and resend in the same conversation". |
| Refresh the snapshot in `model-selection.md` | For an agent that can write the pack's source | Everyone else reads Artificial Analysis live for its own dispatch and reports the stale snapshot. |
| Read the Coding Agent Index | With a browser: the page is charts | Plain fetch reads `/leaderboards/models`; a chart-only figure keeps its snapshot value, marked "not re-read". |
| Functional drive, screenshots, the phone | For a verifier that can run the product | Climb as high as the tools reach; a rung out of reach is a named gap in the report. |
| `grilling`, `to-spec`, `to-tickets`, `implement`, `code-review`, `diagnosing-bugs`, `handoff` | Where those skills are installed: the OpenMausBot bots, not `~/.claude/skills/` or `~/.codex/skills/` on the VM. Four of them fire only when a person invokes them. | "Where one is not installed, do its job directly." |
| Read-only verifier | As prose everywhere; enforced only where the tool has permissions | Devin: `permissions.deny` in the installed copy, or a read-only subagent profile. Elsewhere, a read-only checkout or the bot's approval settings. |
| Log the run in `metrics.csv` | In the pilot folder on the VM | The close report carries the row; whoever holds the pack appends it. |

## Keeping the copies in sync

- The skills are the source. `AGENTS.md` and the two adapters are digests, each stamped with a `synced` date: change a rule in its skill first, then in the digests, then note it in `CHANGELOG.md`.
- Numbers have one home each: 3 rounds, ~10 minutes, 30 minutes in `commander-loop` steps 5–6; the 2-point tie, the 10-point floor, the 30 days in `model-selection.md`. The job packet and the digests mirror them.
- Each `skill.yaml` description equals its `SKILL.md` description.
- The model snapshot has one source, `commander-loop/model-selection.md` in this pack. Installed copies are caches: refresh here, then re-install — on OpenMausBot, re-import.

## Pilot plan (2 weeks, IPO PR loop)

Scope: every IPO-analysis PR and multi-agent task run through the loop. Each run uses a job packet, a named verifier, the 3-round cap, and a metrics row.

Measure per run: rounds to PASS, blocker counts per round (functional / consistency / detail), wall time, waived findings, escapes (defects found after merge), Alan interventions needed.

## Decision gate

Proceed to skill-inspector scan + install (Muse, OpenMausBot all bots, GitHub adhd_combo_skillset, then the other tools in the table) only if, over the pilot:

- Median rounds to PASS ≤ 2, and no run exceeds 3 without meta-review firing.
- Functional blocker trend falls round over round (no flat 17 → 15 pattern).
- Zero escapes attributable to waived findings.
- Alan interventions per run do not increase versus the pre-pilot loop.

If the gate fails, revise the draft or drop it — the pilot exists to find that out cheaply.

## Boundaries

- References existing mattpocock skills (grilling, to-spec, implement, code-review, diagnosing-bugs, handoff); does not duplicate them.
- Red tier (money, credentials, private data, external sending, direct-to-main) always needs Alan's explicit approval; no auto-merge.
- No skill names a model. Who fills each role, on which model, is dated state in `commander-loop/model-selection.md`, re-derived from Artificial Analysis at dispatch.
- A skill is prose — the weakest trust layer. Enforcement comes from pairing it with PR templates, CI checks, bot role prompts, and done_when fields.
