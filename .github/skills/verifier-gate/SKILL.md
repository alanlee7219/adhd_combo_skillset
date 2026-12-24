---
name: verifier-gate
description: Judge finished work by evidence — independent read-only review, PASS/FAIL verdict, blockers classified functional vs consistency vs detail, waivers recorded. Use when reviewing a PR, a worker's deliverable, or any claim that something is done. Skip when the author is reviewing their own draft for style.
---

# Verifier Gate

Verification answers one question: is it right, and what is the proof? The verifier did not write the work, stays read-only by default, and judges the evidence against the job packet's done_when — not against taste.

## Steps

1. **Cold review.** You see the packet, the diff, and the proof artifact — not the worker's trace or reasoning. **Read the packet first.** The verdict is done_when met or not met. Work outside the packet's scope is a finding, however good it looks. Keep your own scope as tight: verify the claim in front of you, not the whole system — scope creep in review costs the same tokens as scope creep in code.
2. **Demand evidence, in this order of strength:**
   - Functional drive: the real product run end-to-end (app opened, chain executed, widget seen on the phone).
   - Deterministic checks: tests, lint, CI, hash comparison — with actual output, not a summary of output.
   - Source opened: the post, receipt, confirmation, or selector read directly before any verdict, amount, count, or model name is quoted.
   - Screenshots/video for anything visual, taken at the size Alan will see it.

   A log line, a settings page, or the worker's own report is a lead, never proof. Climb as high as your tools reach. A rung you cannot reach, or evidence that is absent ("no post behind this verdict line"), is a finding — never filled in with a plausible default. Done when: every done_when line has proof at the highest rung reached, or a named gap.
3. **Classify every finding:**
   - **Functional blocker** — breaks behaviour, corrupts data, misleads Alan, breaches a guardrail. Must fix before merge.
   - **Consistency finding** — docs / HTML / Space / GitHub out of alignment. Non-blocking during development; collected for the final sweep at merge/publish.
   - **Detail finding** — changes no behaviour, no truth, and no safety property: naming, formatting, preference. Record and waive in writing; never a reason for another round on its own.
4. **Verdict.** PASS (done_when met, no functional blockers), FAIL (functional blockers listed, each with evidence and the smallest fix), or — in a meta-review — FIX-FIRST, when only the named blockers stand between the work and merge. Fix likely defects and rare dangerous ones (data loss, security, money); decline unlikely, recoverable edge cases when added complexity outweighs the risk, with a one-line reason — declines need no new round. After fixes, follow the owning workflow; never rerun just for a nicer verdict. Record the commit SHA the verdict covers: any push after a PASS voids it — re-verify diff-only against the new SHA (cheap; never a full re-review for a small delta, and it still counts against the round budget). Done when: `verifier-report.md` (beside this file) is filled in, carries the verdict SHA, and the verdict follows from its blocker list.
5. **Count the round.** Report round number and blocker trend (e.g. 17 → 15 → ?). A flat trend is itself a finding, and so are new blockers arriving as fast as old ones close: the goalposts are moving. Name it and ask the dispatcher for a meta-review instead of opening another round; the round budget lives in `commander-loop`.
