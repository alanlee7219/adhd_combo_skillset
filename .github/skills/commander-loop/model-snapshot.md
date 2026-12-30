## Snapshot

A dated example — a snapshot, not scripture. A refresh replaces every figure and name below.

- **Data date:** 2026-12-15 (dates here are Hong Kong time)
- **Fresh through:** 2027-01-14
- **Log:** 2026-12-15 — first sync, from Alan's brief. 2026-12-16 — Intelligence Index, cost per task, and time per task re-read on the live leaderboard; token prices and the Devin catalog read from `devin models list`; the Devin and OpenMausBot rows checked against the VM.

### Models

| Model (scored variant) | Intelligence | Coding | $ per 1M in / out | Cost per task | Minutes per task |
|---|---|---|---|---|---|
| Claude Fable 5.2 (Max) | 65 | 73 | 8 / 40 | $26.54 | 42.5 |
| GPT-6.3 Astra (Max) | 64 | 68 | 8 / 40 | $6.13 | 12.1 |
| Gemini 4 Neon (XHigh) | 62 | 67 | 3 / 15 | $6.44 | 20.7 |
| GPT-6.2 Astra | 62 | 67 | 8 / 40 | not re-read | not re-read |
| Gemini 4 Carbon (High) | 60 | 65 | 4 / 20 | $7.76 | 26.6 |
| Claude Opus 5.5 (Max) | 59 | 65 | 4 / 20 | $10.04 | 25.7 |
| GPT-6.2 Sol (Max) | 57 | 61; ~44 at low thinking | 2 / 10 | $1.01 | 10.0 |
| Claude Sonnet 5.5 (Max) | 55 | 59 | 2 / 10 | $10.02 | 31.9 |
| Gemini 4 Hydrogen (XHigh) | 54 | 60 | 1.5 / 7.5 | $3.16 | 12.8 |
| Gemini 4 Argon (High) | 51 | not read | 4 / 20 | $7.06 | 28.6 |

- Effort moves the score: GPT-6.3 Astra is 64 at Max and 62 at XHigh; Claude Fable 5.2 is 65 at Max and 62 at XHigh. Treat GPT-6.2 Sol as mid tier.
- Token price and cost per task diverge: the first two rows share a token price and differ about fourfold per task. Rank on cost per task where it is published.
- Coding: the first six rows are the brief's Coding Index. The same figures stand on the site as the Engineering Index, where agentic coding weighs 15%; that index also supplied 61, 59, and 60. No index named Coding Index was found in the pages read. For coding work the Coding Agent Index is the direct measure.
- From the brief only: the GPT-6.2 Astra row (absent from the leaderboard's current view) and "~44 at low thinking". The brief gave ~52–54 for Argon and Hydrogen; the leaderboard shows 51 and 54.

### Coding agents

| Agent | Coding Agent Index | Cost per task | Open to Alan |
|---|---|---|---|
| Copilot Fusion Max | 60 | $4.13 | No Copilot seat is listed. The evaluation was GitHub-funded. |
| Gemini 4 Neon in Antigravity | 59 | $6.86 | Yes — OpenMausBot Gemini bots |
| Claude Fable 5.2 in Claude Code | 58 | $15.47 | Yes — Claude Code on the VM |
| Devin Fusion | 58 | $8.75 | Yes — Devin catalog |
| Claude Opus 5.5 in Claude Code | 58 | $12.61 | Yes — Claude Code on the VM |
| GPT-6.3 Astra (Max) in Codex | 55 | not read | The Codex model list on the VM (2026-12-04) stops at GPT-6.2 |

Figures from the brief. Read on the site: the last row, and 58 for Claude Fable 5.2 (XHigh) in Claude Code. The index and its costs are charts, so the costs were not re-read.

### Availability

| Tool surface | Models | Quota and route state | Where to list models and prove what ran |
|---|---|---|---|
| Muse — orchestrator | Muse itself; Fusion router available | Open | Connectors: Gmail, Drive, GitHub |
| ChatGPT — commander seat | GPT-6.3 Astra, thinking XHigh | **Paused for quota (as of 2026-12-15)**; Devin substitutes. Flat-plan seat. | Model selector on screen, screenshot. 「工作」tab, English Q&A; keep the browser window open while a reply is pending. |
| Devin — CLI and OpenMausBot Devin bots | Devin catalog, 58 families, among them Claude Fable 5.2, GPT-6.3 Astra, Gemini 4 Neon, Fusion | Open. Priced per token. | `devin models list`; `--model` or `/model`. A bot set to `agent-default` hides its model. |
| OpenMausBot — Commander, MausBot | Claude Opus 5.5 | Open; commander duty falls under the Claude suspension in the last row | The task record, not the bot setting: OpenMausBot can fail over to another model at a limit. |
| OpenMausBot — Verifier | Codex, GPT-6.1 Sol (bot record 2026-12-16) | Open, unless Codex shares ChatGPT's paused quota — not checked. Reselect to GPT-6.2 Sol to match the snapshot pick below, or keep 6.1 and re-rank. | Task record |
| OpenMausBot — Gemini bots | Antigravity: Gemini 4 Neon, Carbon, Argon. The VM's model lists (2026-12-04) show Neon, Carbon, Hydrogen. | Open | Task record |
| Claude Code on the VM | Subscription login; its list includes Claude Fable 5.2 and Opus 5.5 | Open | `/model` |
| Claude web | Free tier: Opus unavailable | Out | — |
| Claude as commander | Any Claude route | **Suspended unless Alan recalls it** | — |

### Picks on this snapshot

An example of the procedure's output, not an assignment.

| Role | Pick | How the rule got there | Fallback chain |
|---|---|---|---|
| Commander, meta-review | GPT-6.3 Astra (Max) via Devin | With Claude suspended for this role and the ChatGPT seat paused, 64 is the best open score. Gemini 4 Neon and GPT-6.2 Astra tie it at 62: the first is the worker's own, the second has no cost read. Were Claude open, Claude Fable 5.2 (65) would tie too, at about four times the cost per task. | GPT-6.2 Astra via Devin (62) → Gemini 4 Carbon via Devin or Antigravity (60). The ChatGPT seat re-enters when its quota resumes: 62 at XHigh is a tie, and a flat-plan seat wins a tie. |
| Worker — coding, every tier | Gemini 4 Neon in Antigravity | The open agents tied at the top score 58–59; the lowest cost per task among them is $6.86. Nothing cheaper clears the floor, so green gets the same pick. | Devin Fusion ($8.75) → Claude Opus 5.5 in Claude Code ($12.61) → Claude Fable 5.2 in Claude Code ($15.47) |
| Verifier | GPT-6.2 Sol via Codex (requires switching the Verifier bot from its current GPT-6.1 Sol; until then use the same model via Devin) | 57 clears the floor of 55; OpenAI is not the worker's family; $1.01 is the lowest cost per task among those. | The same model via Devin → Claude Sonnet 5.5 ($10.02) → Claude Opus 5.5 ($10.04) |
| Intake, triage, research sweep | GPT-6.2 Sol via Devin or Codex | The lowest cost per task that clears the floor, and the fastest of the candidates. | GPT-6.3 Astra (Max) via Devin ($6.13) → Gemini 4 Neon via Antigravity ($6.44) |
