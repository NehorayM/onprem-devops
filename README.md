# On-prem DevOps group project

Production-level on-prem platform on 5 physical servers: OpenStack (Kolla-Ansible) → Kubernetes in VMs → CI/CD, GitOps, monitoring and a web app. Team project, InfinityLabs R&D.

## Start here

- `CLAUDE.md`: goal, rules, current phase. Claude Code loads it automatically.
- `docs/status.md`: who is working on what right now.
- `docs/servers.md` and `docs/network.md`: the facts.
- `docs/team.md`: how to join.
- `docs/git-workflow.md`: how all teams work together in git, step by step, and the System team.
- `CONTRIBUTING.md`: the short version.

## Working with Claude Code

Open Claude Code in the repo root. Team commands:

| Command | When |
|---|---|
| `/start` | Start of every session |
| `/claim <resource> <what>` | Before changing a server, the switch or a service |
| `/log [note]` | After each finished step |
| `/release <resource>` | When done with a resource |
| `/handoff` | End of session |

Shared permissions are in `.claude/settings.json`: Claude cannot read `secrets/`, and asks before `git push`, `ssh`, `ansible-playbook` and `kolla-ansible`.
