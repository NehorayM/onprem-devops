# Team

Four pairs plus a leader, as in `docs/plan.md`. Add your name and the short log name you use in `docs/log/` and claims.

| Pair | Names (log names) | Owns | Main repo |
|---|---|---|---|
| Team leader | @Hades | Repos, merge approvals, decisions, docs, daily sync | `docs` |
| **System** | Nehoray (`nehoray`) + Claude Code | Ansible, switch, Ubuntu Server on the hosts, VMware ESXi, OpenStack | `infra-ansible` |
| Infra & Platform | | Kubernetes VMs and kubeadm, MetalLB, ingress, storage, GitLab, Nexus | `infra-ansible` |
| App & Test | | Chess App, tests, Dockerfile, Helm chart, MongoDB | `chess-app` |
| CI/CD & GitOps | | GitLab CI, runners, Argo CD, promotion, branch protection, pipeline Slack | `ci-templates`, `gitops` |
| Sec & Obs | | Vault, SonarQube, Trivy, Prometheus, Grafana, Loki, Alloy, alerts | `gitops` (platform apps) |

The System team (decided by Nehoray, 2026-12-21) takes the server-level part of the plan's Infra & Platform pair. The rest of Infra & Platform stays as in the plan unless the leader moves it. How the System team works: `docs/git-workflow.md`, section 11.

## Original split (3 sub-teams, before the plan)

Kept for reference. The plan's 4 pairs above replace it for the 7-day sprint.

- **Platform:** servers, Ansible, OpenStack, GitLab, Kubernetes, Nexus, Vault, networking, switch.
- **CI/CD and Security:** Jenkins, pipelines, SonarQube, Trivy, Slack, ArgoCD, Helm.
- **App and Observability:** web app, MongoDB, tests, Docker, Prometheus, Grafana, Loki.

## Daily rhythm

- Morning sync, 15 minutes: done, next, blocked.
- Evening checkpoint: show the day's checkpoint working.
- Blockers go to the leader straight away.

## Getting started (new teammate)

1. Accept the GitHub invite, clone the repo, open Claude Code in the repo root so it loads `CLAUDE.md`.
2. Copy `CLAUDE.local.md.example` to `CLAUDE.local.md` and fill it in.
3. Add yourself to the table above.
4. Ask Infra & Platform to add your SSH public key to the servers you need.
5. Run `/start`.

## GitLab accounts (http://10.1.50.16, created 2026-12-21)

Emails are stored only in GitLab, not here. Passwords: random at creation, nobody knows them. An admin sets a temporary password in **Admin → Users → Edit**; GitLab forces a change at first login. No SMTP yet, so "forgot password" emails do not work.

| Name | GitLab user | Team role | GitLab instance | Group `do30` |
|---|---|---|---|---|
| Meytar Bialogorsky | `meytar` | Team leader | **Administrator** | Owner |
| Dan Zaborov | `danza` | CI/CD | **Administrator** | Owner |
| Amir Gablinger | `amir` | CI/CD management | **Administrator** | Owner |
| Gal Elhiani | `galelhiani` | Head of Security & Observability | **Administrator** | Owner |
| Noam Kux | `noamkux` | Infra | Regular | Maintainer |
| Ron Cohen | `ronco` | Infra | Regular | Maintainer |
| Amir Malul | `amirmalul` | Head of Development | Regular | Maintainer |
| Tomer Bahar | `tomerbahar` | R&D dev | Regular | Maintainer |
| Nehoray | `root` for now | System | Administrator | Owner (via root) |

Open: a personal account for Nehoray.

## OpenStack accounts (Horizon http://10.1.50.11, domain `default`)

| User | Who | Roles |
|---|---|---|
| `admin` | Kolla built-in, System team | admin on everything |
| `noamkux` | Noam Kux, Infra | admin on project `admin` (whole cloud), admin + member on `infra` |
| `ronco` | Ron Cohen, Infra | same as noamkux |

Passwords are set by Nehoray in Horizon and changed by each user. Team VMs (Kubernetes etc.) go in project `infra`.
