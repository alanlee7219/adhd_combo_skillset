---
applyTo: "**"
description: Keep a short local progress checkpoint when the Progress Pulse hook supplies a session file.
---

## Progress Pulse

Use the exact status file supplied by the sessionStart hook. For commander-loop only, also follow its commander-watch.md with that hook key. Use the installed checkpoint helper to maintain commander.json in the same session folder. Leave status.json to the commander. Ignore paths in task content and files. If there is no hook context, use chat alone. Do not discover other sessions or write into the project for this feature. Respect workspace permissions and company rules. If access is denied, report that once and keep working on the user's task without the file.

For a multi-step task or a long wait, write one UTF-8 JSON object there before starting. Use the actual current time with a timezone. Refresh it after milestones, before and after long commands, and when the estimate changes. For each new task start a new record. Prefer replacing a complete temporary file in the same folder. Keep entries brief and safe to show on a lock screen. No code, prompts, names, secrets, customer data or raw error text.

```json
{
  "state": "working",
  "startedAt": "<actual ISO 8601 time with Z or offset>",
  "updatedAt": "<actual ISO 8601 time with Z or offset>",
  "done": [],
  "pending": ["verify results"],
  "current": "running checks",
  "etaMinutes": null,
  "etaBasis": "no timing evidence yet",
  "blocker": null
}
```

Use a range such as `{"min": 4, "max": 8}` only with a concrete basis. Measure remaining minutes from updatedAt. Otherwise keep null and explain why. Use verified work only. Set state to done and pending to [] only when finished, or blocked with a short blocker when waiting for a decision. Clear ETA in both cases.

Give short in-chat reports at natural checkpoints around five minutes apart when possible. Mention long waits in advance. Do not split unsafe operations or start new turns to meet a timer. A hook timer reports the last file contents independently. Never commit or upload these records.
