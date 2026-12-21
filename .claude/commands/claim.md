---
description: Claim a server or service before changing it
argument-hint: <resource> <what you will do>
---

Claim: $ARGUMENTS

1. `git pull --rebase`.
2. Read `docs/status.md`. If the resource is already claimed by someone else, stop and tell me who holds it and since when.
3. Otherwise add a row: resource, my log name (from `CLAUDE.local.md`), today's date, what I will do. Remove it from "Next up" if it is there.
4. Commit only `docs/status.md` with message `claim: <resource> (<name>)` and show me the commit.
5. Ask me before pushing. After my yes, push. If the push is rejected, pull again and re-check the claim.
