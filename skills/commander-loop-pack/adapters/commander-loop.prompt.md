---
description: Run the commander-loop bundle — auto model selection, verifier-gate, correction-to-structure
agent: agent
argument-hint: "[task]"
---

Invoke the `commander-loop` skill for this task: ${input:task}

That invocation automatically bundles all three components — do not wait for separate requests:

1. **Auto model selection** — apply `model-selection.md` in the commander-loop skill: rank candidates on Artificial Analysis (artificialanalysis.ai), filter to models available in this tool on an open quota, choose per role and blast-radius tier, record model + data date + fallback chain in the job packet.
2. **verifier-gate** — every run is judged by evidence under that skill; independent verifier for yellow/red, same checklist against deterministic gates for green.
3. **correction-to-structure** — close every run with its check; repeated corrections land at the strongest layer, otherwise state "no recurring correction".

If the skills are not discoverable in this workspace, read them from `.github/skills/commander-loop/SKILL.md`, `.github/skills/verifier-gate/SKILL.md`, and `.github/skills/correction-to-structure/SKILL.md` and follow them directly.
