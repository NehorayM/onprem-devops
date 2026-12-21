# CLAUDE.md — On-prem DevOps group project (shared)

This file is shared by the whole team through git. Every teammate's Claude reads it.
Personal preferences (language, who you are) go in your own `CLAUDE.local.md`, which git ignores.

## Goal

Build a production-level, on-premises platform for a new web application, on physical servers, as a team.
Layers: physical servers → OpenStack (Kolla-Ansible) → Kubernetes in VMs → CI/CD, GitOps, monitoring, the app.
Later phase (out of scope now): move to Azure with managed services and Terraform.

## Where things are

| Path | What |
|---|---|
| `docs/status.md` | **Who works on what right now.** Claims on servers and tasks. Read first. |
| `docs/servers.md` | Every machine: IP, hardware, OS, role, state |
| `docs/network.md` | LAN, IP plan, switch, open network questions |
| `docs/decisions/` | Decision records, one file each (why we chose X) |
| `docs/log/` | Work log, one file per day per person: `YYYY-MM-DD-<name>.md` |
| `docs/team.md` | Team members, sub-teams, owners |
| `ansible/` | Inventory and playbooks. Run Ansible from inside this folder |
| `docs/hardware/` | Raw hardware output per server, and the collect script |
| `docs/photos/` | Photos of switch, cabling, screens |
| `.claude/commands/` | Team slash commands: `/start`, `/claim`, `/release`, `/log`, `/handoff` |
| `secrets/` | Local only, never in git. Real secrets go to Vault when it exists |

## Collaboration rules (for people and their Claude)

1. **Start of session:** run `/start`. It pulls, reads `docs/status.md`, and shows what is claimed.
2. **Before changing a server, the switch or a shared service:** it must be claimed by you in `docs/status.md` (`/claim`). If someone else holds it, stop and ask your human. Read-only checks need no claim.
3. **One writer per server.** Two people running Ansible or installs on the same host at the same time is the main way we break things.
4. **After each finished step:** add a log entry (`/log`) and update `docs/servers.md` or `docs/network.md` if a fact changed. Release the claim (`/release`).
5. **Decisions** (tool choice, IP ranges, architecture) get a file in `docs/decisions/`. Status `proposed` until the team agrees, then `accepted`. Do not undo an accepted decision without a new record.
6. **Git:** short branches, small commits, pull before push. `main` must always reflect reality. Doc-only fixes to status/log may go straight to `main`; config and playbooks go through a merge request with one reviewer.
7. **End of session:** `/handoff`. Commit and push, so the next person's Claude sees the truth.
8. Claude never pushes, merges, or edits `docs/decisions/` as `accepted` without its human's explicit yes.

## Safety rules (every Claude, every machine)

- Default to read-only commands.
- Ask your human before changing any setting, installing anything, or editing files outside this repo.
- Ask before scanning the network (ping sweep, nmap). It may be against the organization's policy.
- Never store, print or commit passwords, tokens or keys. Not in files, not in commit messages, not in logs. Secrets go to Vault later.
- Before destructive commands (wipe, format, delete, reinstall), state exactly what will be lost and wait for an explicit yes.
- Switch: ask first and explain what could break. A wrong VLAN change can cut off all servers. Never write the switch password anywhere in the repo.
- Do not run `apt upgrade` or reboot shared servers without a claim and a heads-up in `docs/status.md`.
- `ansible/prepare.yml` is for future Kubernetes VMs. Never run it on the physical servers.

## Current phase (update when it changes)

- server1-3: Ubuntu 24.04.5 installed, SSH keys and passwordless sudo work. Next: Kolla-Ansible (server2 controller + network, server1/3 compute).
- server4: Ubuntu 24.04.5 ready at `10.1.50.13`, role not decided.
- server5: planned VMware ESXi 8 host for Vault + Grafana/Prometheus, outside OpenStack.
- Blockers: second NIC for server2, IP reservations from the network admin (see `docs/network.md`).

## Target stack

| Area | Tool |
|---|---|
| Server provisioning | Ansible |
| Private cloud | OpenStack via Kolla-Ansible 2026.1 |
| Source code + deploy config | Self-hosted GitLab |
| Container orchestration | Kubernetes in OpenStack VMs (kubeadm or RKE2) |
| CNI / LB / Ingress / Storage | Calico, MetalLB, Ingress-NGINX, Longhorn or NFS |
| Certificates | cert-manager |
| CI | Jenkins master + agent |
| Image builds | Kaniko or BuildKit |
| Static analysis / scanning | SonarQube, Trivy |
| Notifications | Slack |
| GitOps | ArgoCD |
| Registry / artifacts | Nexus |
| Secrets | Vault + External Secrets Operator |
| Monitoring | Prometheus, Grafana, Loki, Alertmanager to Slack |
| App | Web app with users, login sessions, MongoDB |
| Tests | pytest + Selenium |
| Environments | dev / stg / main |
