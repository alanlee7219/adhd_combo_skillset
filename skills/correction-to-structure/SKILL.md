---
name: correction-to-structure
description: Turn a repeated correction into structure — land every recurring fix at the strongest layer that can hold it, architecture first, human review last. Use when Alan corrects the same thing twice, a verifier keeps finding the same class of error, or a manual cleanup repeats. Skip for one-off mistakes with no pattern.
---

# Correction to Structure

Agents copy existing patterns and take shortcuts, so make the easy path the correct path. Every repeated correction is a process bug: the fix belongs upstream, at the strongest layer that can enforce it deterministically. Memory in the repo is cheaper than memory in the prompt.

## The ladder

Land the fix at the highest rung that can hold it — deterministic beats persuasive:

1. **Architecture / data structure** — make the wrong thing impossible or unrepresentable. (Example: margin snapshot takes the largest value across sources in code, so no agent can pick the small one.)
2. **Lint / test / CI** — a deterministic check turns red, so review stops re-arguing it. Every behaviour change ships with its behaviour test updated in the same PR. (Example: allotment pending before announcement time is a coded state with a retry test, not a judgement call.)
3. **Skill / rule / memory** — prose guidance for what only judgement can decide; the weakest rung that still scales. One authoritative place per meaning — in a repo, the `AGENTS.md` most agents load — and pointers elsewhere. (Example: three-side consistency as a final-sweep rule in `commander-loop`.)
4. **Human review** — reserved for subjective judgement and red-tier decisions. The most expensive layer and the only one that cannot scale; spend Alan's attention only here.

## Steps

1. **Name the pattern.** State the repeated error in one sentence with two instances. One instance is an anecdote; two is a pattern.
2. **Pick the rung.** Ask in order: can the structure forbid it? can a check catch it? can a rule prevent it? Only when all three answer no does it stay with human review — and say so explicitly.
3. **Land it.** Implement at the chosen rung in the same change that fixes the instance, where practical. A correction that only fixes the instance leaves the process broken.
4. **Prove it.** Show the check going red on the old behaviour and green on the new, or the rule being followed on the next run. Record where it landed so the next agent finds the structure instead of re-deriving it.
5. **Prune downward.** When a fix moves up the ladder, delete or shorten the prose that used to carry it. Sediment — stale rules nobody follows — is how rule files lose authority.
