# Findings log

Private append-only dispatcher record. To prevent duplicate or stale delivery, atomically check ID, membership, same parent revision and input, cap and prior sequence before append. Repeated ID returns prior receipt. Conflicts freeze delivery. One target per event. No model wakeups. Deliver at next safe boundary before costly work.

`seq | UTC | parent@revision | input digest | event ID | from → to | type | summary | evidence ref | reply/corrects ID or -`

Types are FAILED_HYPOTHESIS, BLOCKER, INTERFACE_CHANGE (proposal), COUNTEREXAMPLE, VALIDATED_FINDING. Append recipient action proof separately. Never forward receipts as advice.
