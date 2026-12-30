---
name: verifier-gate
description: Judge finished work by evidence — independent read-only review, PASS/FAIL verdict, blockers classified functional vs consistency vs detail, waivers recorded. Use when reviewing a PR, a worker's deliverable, or any claim that something is done. Skip when the author is reviewing their own draft for style.
---

# Verifier Gate

Green uses deterministic checks. Yellow/red require a cold independent read-only verifier. To prevent false PASS the dispatcher checks the current domain/config qualification receipt. Only the curator loads `qualification.md` when due, absent or invalid. Never share the case key, trace, board, ledger or worker deliberation with the reviewer.

Use `review.md` for evidence and verdicts. Use `verifier-report.md` for a formal review. Return the bound result to the dispatcher. Flat blockers or three rounds route to independent meta-review. FIX-FIRST never authorizes release.
