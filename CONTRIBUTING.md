# How we work

Full guide with step-by-step commands: `docs/git-workflow.md`. This file is the short version.

## Git

- `main` is the truth about the real servers. Keep it accurate.
- Pull before you start, push when you finish. Do not sit on unpushed claims.
- Small direct commits to `main` are fine for: `docs/status.md`, `docs/log/`, typo fixes.
- Everything else (playbooks, inventory, configs, decisions) goes on a branch and through a merge request with one reviewer from the team.
- Branch names: `feature/<team>-<topic>`, for example `feature/sys-kolla-globals` (see `docs/git-workflow.md`).
- Commit messages: `<area>: <what>`, for example `ansible: add server4 to inventory`, `claim: server5 (nehoray)`.
- Never force-push to `main`.

## Secrets

- Never commit passwords, tokens, keys, kubeconfigs or Kolla `passwords.yml`.
- Local secrets live in `secrets/` (git ignored). Shared secrets go to Vault when it is up. Until then, share them face to face, not in chat or git.
- If a secret is committed by mistake: tell the team, rotate the secret. Deleting the commit is not enough.

## Changing shared infrastructure

1. Claim it in `docs/status.md`.
2. Do the work. Prefer Ansible over manual commands, so it is repeatable.
3. Log it in `docs/log/`. Update `docs/servers.md` or `docs/network.md`.
4. Release the claim.

## Decisions

Anything that others depend on (IP ranges, tools, roles of servers) gets a record in `docs/decisions/`. Propose it, get one teammate's OK, then mark it accepted.
