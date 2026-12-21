---
description: Release a claim when the work is done or paused
argument-hint: <resource>
---

Release: $ARGUMENTS

1. `git pull --rebase`.
2. In `docs/status.md`, remove my row for that resource. If the work is not finished, add what is left to "Next up".
3. Make sure a log entry for this work exists (if not, run the `/log` steps first).
4. Commit with message `release: <resource> (<name>)`, ask me, then push.
