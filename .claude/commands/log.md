---
description: Add a short work log entry for what was just done
argument-hint: [optional note]
---

Note from me: $ARGUMENTS

1. File: `docs/log/<today YYYY-MM-DD>-<my log name>.md`. Create it with a `# Log <date> (<name>)` header if missing. One file per person per day, so we do not get merge conflicts.
2. Add bullets: what was done, on which host, the result and how it was verified. Facts only, no secrets, no passwords, no tokens.
3. If a fact about a machine or the network changed, update `docs/servers.md` or `docs/network.md` too.
4. If a decision was made, propose a new file in `docs/decisions/` with status `proposed`.
5. Show me the diff. Commit after my OK. Do not push unless I ask.
