---
description: End a session - log, release or update claims, commit, push
---

1. Run the `/log` steps for anything not logged yet.
2. For each of my claims in `docs/status.md`: release it if done, or update "Doing" with where I stopped.
3. Update "Current phase" in `CLAUDE.md` if it changed.
4. Run `git status` and check no file from `secrets/`, no `CLAUDE.local.md` and nothing that looks like a password or key is staged.
5. Commit, show me a 3-line summary for the team, ask me, then push.
