# CLAUDE.md — On-prem DevOps group project (shared)

This file is shared by the whole team through git. Every teammate's Claude reads it.
Personal preferences (language, who you are) go in your own `CLAUDE.local.md`, which git ignores.

## Goal

**The plan is `docs/plan.md`** (7-day plan, Dec 20 2026, by the team leader). Read it before any task and stay in sync with it. If this file and the plan disagree, the plan wins; flag the gap to your human instead of silently picking one.

By the end of day 7 the **Chess App** runs in `review-<mr-id>`, `stg` and `prod` namespaces on a 3-node kubeadm cluster, in VMs on our own OpenStack. Every change reaches the cluster through GitLab CI and Argo CD, never by hand.
Layers: physical servers → OpenStack (Kolla-Ansible + KVM) → 3 Kubernetes VMs → GitLab CI, Argo CD, Vault, monitoring, the app.
Later phase (out of scope now): move to Azure.

## Physical servers vs the plan

The plan assumes 3 OpenStack hosts plus a tooling host outside OpenStack. We have 5 machines:

| Server | Role | Plan item |
|---|---|---|
| server2 `10.1.50.11` | OpenStack controller + network node (only SSD, 6 cores) | "controller on one host" |
| server1, server3, server4 `10.1.50.10/12/13` | OpenStack compute, one Kubernetes VM each | "compute on all three", "one VM on each physical host" |
| server5 `10.1.50.14` | VMware ESXi 8 (free, Host Client only, **no vCenter**). VMs for the tooling host | "tooling host outside OpenStack" |

Open gaps to raise with the leader:
- **Tooling host RAM:** server5 has 16GB. GitLab (~4-8GB) + Nexus (~4GB) + SonarQube (~4GB) + Vault do not all fit. Decide what moves (for example SonarQube or Nexus into the cluster) or get more RAM.
- **server2 has one NIC.** Kolla-Ansible's network node needs a second interface without an IP (`neutron_external_interface`). Fix: USB adapter, or a veth pair on a Linux bridge (apply with `netplan try`).
- **Jenkins vs GitLab CI:** mentor's written OK needed on day 1.
- **Floating IPs and MetalLB ranges** must be reserved with the network admin (`docs/network.md`).

## Where things are

| Path | What |
|---|---|
| `docs/plan.md` | **The 7-day plan: decisions, pairs, day-by-day tasks, risks, definition of done** |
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

- Plan day 1 (foundations). Servers are ready before the plan's Ansible base role exists.
- server1-4: Ubuntu 24.04.5, SSH keys and passwordless sudo work, all answer `ansible physical -m ping`.
- server5: waiting for the ESXi 8 ISO (downloaded with a personal Broadcom account), then USB install.
- Blockers: second NIC for server2, IP reservations, tooling host RAM (see gaps above).

## Stack (from `docs/plan.md`)

| Area | Tool |
|---|---|
| Server provisioning | Ansible (repo `infra-ansible`) |
| Private cloud | OpenStack 2026.1 via Kolla-Ansible, KVM, Ubuntu 24.04 hosts |
| Kubernetes | kubeadm, 3 VMs, one per compute host |
| LB / Ingress / Storage | MetalLB, Gateway API or a maintained ingress controller (**not ingress-nginx, retired March 2026**), Cinder CSI or local-path |
| Source control and CI | Self-hosted GitLab + GitLab CI runners (Jenkins only if the mentor rejects GitLab CI) |
| CD | Argo CD watching a separate `gitops` repo |
| Registry | Nexus: Docker hosted + Helm repo |
| Secrets | Vault (not dev mode), GitLab CI via JWT auth, pods via Vault Agent Injector or External Secrets Operator |
| Security | SonarQube quality gate, Trivy image scan |
| Observability | Prometheus, Grafana, Loki, Grafana Alloy, Alertmanager |
| Notifications | Slack from GitLab CI, Argo CD, Alertmanager |
| App | Chess App, users, sessions, MongoDB behind one data-access layer (later Postgres) |
| Tests | Unit, Selenium integration, smoke, full regression on stg |
| Environments | `review-<mr-id>`, `stg`, `prod` namespaces in one cluster |
| Branching / versions | GitLab Flow: `feature/*` → `main` → `prod` (leader only). SemVer tags, build once, promote by digest |

## Repos (in GitLab, per the plan)

`infra-ansible`, `chess-app`, `ci-templates`, `gitops`, `docs`. This GitHub repo (`NehorayM/onprem-devops`) is the bootstrap docs repo until GitLab is up; then it moves to the `docs` repo.
