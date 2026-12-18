# Changelog

## 2026-12-19 — work-order rules from Peter Steinberger's codex-first / autoreview

Alan approved merging four rules (via @0xCodila's GPT-6.3 Astra team prompt, sourced from steipete/agent-scripts `codex-first` and openclaw/agent-skills `autoreview`, MIT): fresh worker session per work order; escape hatch on every hard prohibition, stop-report = success; multi-PR series skeleton with landed-PR precedent and explicit "do not start PR N+1"; verifier declines unlikely recoverable findings with a one-line reason, no rerun for a nicer verdict. Landed in `commander-loop/SKILL.md` (Packet, Dispatch, Guardrails), `commander-loop/job-packet.md`, `verifier-gate/SKILL.md`, and the `AGENTS.md` digest.

## 2026-12-16 — portability and model selection

Fine-tune against `brief.md`, edited in place by Devin (the session reports its model as Claude Fable 5.2 Max). Nothing was installed, pushed, or published. Dates are Hong Kong time.

### Structure

- `templates/` dissolved. `job-packet.md` and `escalation-bundle.md` moved beside `commander-loop/SKILL.md`; `verifier-report.md` moved beside `verifier-gate/SKILL.md`. Why: skill loaders copy one folder at a time, so a pointer to the pack root broke on install.
- `model-selection.md` sits in `commander-loop/`, not at the pack root, for the same reason.
- New files: `AGENTS.md`, `adapters/muse-instructions.md`, `adapters/gpt-custom-instructions.md`, `commander-loop/model-selection.md`, this file.

### commander-loop/SKILL.md

- **Description.** 339 → 310 characters. Added the trigger "needs a model chosen for a role"; compressed the identity clause to nouns. Why: the new branch needs its trigger, and at 310 characters the skill fits the OpenMausBot prompt index on the 52-skill bots (simulated; 13 bytes spare).
- **Intro and Roles.** "Head chef" folded into Alan's role line (it said the same thing twice). The orchestrator is "the agent running this loop", no longer "(Muse)". The commander route — Devin, GPT 6.3 Astra XHigh, the 「工作」tab, the Claude suspension — moved to the dated Availability table. Why: no skill names a model or a tool as a permanent answer.
- **Step 2, Packet.** Field list removed: the template is the one source for fields.
- **Step 3, Dispatch.** Model choice goes through `model-selection.md`; "a subscribed worker" spelled out as "subscriptions Alan already pays".
- **Step 4, Verify.** The handoff now names `verifier-gate`. Why: several tools open a skill only when it is named.
- **Step 5, Loop.** Meta-review states its output (FIX-FIRST) and takes its finding classes from `verifier-gate` instead of restating them. Completion criterion added.
- **Step 6, Stall.** Bundle field list removed (template is the source). "Keep the browser window open" moved to the ChatGPT row of the Availability table; the portable rule stays. Completion criterion added.
- **Step 7, Close.** The consistency sweep now has a step that runs it — it was a rule no step owned. The report lists each model that ran, with evidence. Completion criterion added.
- **Guardrails.** Two evidence bullets merged into one that points at `verifier-gate` step 2. Token discipline phrased positively. The skill-reuse bullet gained "where one is not installed, do its job directly".

### commander-loop/model-selection.md (new)

- A seven-step procedure: get the data, rank, filter to what can run, pick by role and tier, chain, record, prove what ran.
- Role rules for commander and meta-review, coding worker, verifier, intake; three refresh triggers plus the red-tier check; a snapshot dated 2026-12-15, fresh through 2027-01-14.
- Three dated tables — models, coding agents, availability — and the picks the procedure yields on them, labelled as an example.
- My calibration, where the brief left a number open: scores within 2 points tie; the floor is 10 points below the best available score; ties break on independence, then cost to Alan, then speed. These reproduce the brief's "Neon/Sol class" and the Codex Sol verifier.

### Templates

- `job-packet.md`: a model field per role, plus `Model data` and `Fallback chain`. The stop-conditions line names the round budget without repeating its number.
- `verifier-report.md`: a `Verifier` line (agent, model, evidence) and an evidence-gaps check.
- `escalation-bundle.md`: moved, text unchanged.

### verifier-gate/SKILL.md

- The "Anti-obsession rules" section is folded into the steps where each rule applies: the detail test into step 3, moving goalposts into step 5, review scope into step 1, absent evidence into step 2. All four rules survive.
- Step 2 adds "climb as high as your tools reach; a rung you cannot reach is a finding", and treats a model name as a claim that needs its source. Why: verifiers differ in what they can run.
- Step 5 asks "the dispatcher" for a meta-review, so the skill works without `commander-loop` loaded.
- Completion criteria added to steps 2 and 4. Description unchanged.

### correction-to-structure/SKILL.md

- The Guardrails section is gone: "deterministic beats persuasive" and "the weakest rung that still scales" moved into the ladder; "never let a skill carry what a test could carry" restated the ladder; the cost sentence was exposition and is deleted.
- Rung 3 names the repo's `AGENTS.md` as the place most agents load. Steps and description unchanged.

### skill.yaml (all three)

- Descriptions now equal the `SKILL.md` descriptions; they had lost the "Skip…" sentence. Other keys unchanged.

### AGENTS.md (new)

- The loop's rules as one marked block, 3,593 characters, inside the 4,000 that Copilot code review reads. Unnumbered, so it can sit inside an `AGENTS.md` that already numbers its rules.

### adapters/ (new)

- `muse-instructions.md`: the loop from the orchestrator's seat, naming the three skills so Muse opens them.
- `gpt-custom-instructions.md`: a 1,474-character block for the commander or verifier seat, and the list of Project files.

### README.md

- New: Install (seven tools), Portability flags, Keeping the copies in sync.
- The commander-route bullet under Boundaries became a pointer to `model-selection.md`. Pilot plan and decision gate keep their criteria; the gate's install list now ends "then the other tools in the table".

### Untouched

- `metrics.csv`, `brief.md`. `devin-output.log` is this session's output log, not part of the pack.

### Checked while editing

- Artificial Analysis, live: the Intelligence Index matches the brief for seven models; Hydrogen reads 54 and Argon 51 against the brief's ~52–54; GPT-6.2 Astra is absent from the current view, so its row stands unchecked. GPT-6.3 Astra is 62 at XHigh. The brief's Coding Index figures are the site's Engineering Index figures.
- `devin models list`: 58 families, token prices equal to the brief's.
- OpenMausBot on the VM: the Verifier bot is set to `gpt-6.1-sol`; the Devin Commander and Devin Verifier bots run `agent-default`.
- The role rules replayed in a script on the snapshot tables give the picks table.
- `gh skill install . --from-local --all --dir <scratch>` copies all three folders with their sibling files.
- Devin loaded a scratch copy of `AGENTS.md` as an always-on rule when this session worked in its folder.
- Each `SKILL.md` parses with a YAML parser and with OpenMausBot's single-line reader; every file pointer resolves; no invisible characters.
- `skillspector` is not installed on the VM, so no static scan was run.

### Open questions

Decisions the brief did not cover. Each has a working default in the files.

1. The Claude suspension is recorded as covering the commander role on any Claude route; Claude models stay eligible as worker and verifier. If it covers only the Claude seat, Claude Fable 5.2 via Devin (65) ties for commander, loses the tie on cost per task, and heads the fallback chain.
2. The brief lists Muse twice; both lines sit in the Muse row. If the second was Copilot, no Copilot seat is listed and Copilot Fusion Max stays filtered out.
3. The verifier is the cheapest model that clears the floor, at every tier. Say if red tier should take the strongest instead.
4. When the ChatGPT quota resumes, the seat returns through the procedure (a tie at XHigh, won as the flat-plan seat) rather than by standing rule.
5. Whether the Codex quota pauses together with ChatGPT's is not known here; the verifier's chain starts with the same model via Devin.
6. "Worker — other work" (ops, content) ranks on the Intelligence Index: my completion, the brief names coding workers only.
7. `metrics.csv` keeps its header; the `worker` and `verifier` cells can carry "agent + model".
