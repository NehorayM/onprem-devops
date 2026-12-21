# CLAUDE.md — On-prem DevOps group project (shared)

This file is shared by the whole team through git. Every teammate's Claude reads it.
Personal preferences (language, who you are) go in your own `CLAUDE.local.md`, which git ignores.

## Goal

Build a production-level, on-premises platform for a new web application, on physical servers, as a team.
Layers: physical servers → OpenStack (Kolla-Ansible) → Kubernetes in VMs → CI/CD, GitOps, monitoring, the app.
Later phase (out of scope now): move to Azure with managed services and Terraform.

**Order of authority:**
1. **What we built and decided on the real servers** (`docs/servers.md`, `docs/network.md`, `docs/decisions/`, `docs/log/`, the safety rules below) comes first. It is the verified state of the hardware.
2. **The 7-day plan, `docs/plan.md`** (Dec 20 2026, team leader) sets the schedule, the pairs and the app scope. Read it before any task and stay in sync with it.
3. If the plan contradicts something we already built or decided, do not change the built thing to match the plan. Flag the gap to your human and to the leader.

The app is the **Chess App**: `review-<mr-id>`, `stg` and `prod` namespaces on a 3-node kubeadm cluster in OpenStack VMs, delivered through GitLab CI and Argo CD, never by hand.

## Physical servers vs the plan

The plan assumes 3 OpenStack hosts plus a tooling host outside OpenStack. We have 5 machines:

| Server | Role | Plan item |
|---|---|---|
| server2 `10.1.50.11` | OpenStack controller + network node (only SSD, 6 cores) | "controller on one host" |
| server1, server3, server4 `10.1.50.10/12/13` | OpenStack compute, one Kubernetes VM each | "compute on all three", "one VM on each physical host" |
| server5 `10.1.50.14` | VMware ESXi 8 (free, Host Client only, **no vCenter**). Ubuntu VM with **Vault and Grafana + Prometheus**, outside OpenStack (our decision), plus other tooling if RAM allows | "tooling host outside OpenStack" (the plan puts Prometheus/Grafana in the cluster: open gap) |

Open gaps to raise with the leader:
- **Tooling host RAM:** server5 has 16GB. GitLab (8GB, running) + Nexus (~4GB) + SonarQube (~4GB) + Vault do not all fit. Decide what moves (for example SonarQube or Nexus into the cluster) or get more RAM.
- **Jenkins vs GitLab CI:** mentor's written OK needed on day 1.
- **Floating IPs and MetalLB ranges** are in use but not reserved with the network admin (`docs/network.md`).
- **Kolla images:** we run the upstream quay.io test images. Production needs our own images (kolla-build) in our registry.

## Infrastructure as built (2026-12-21)

| Thing | Where | How it was set up |
|---|---|---|
| OpenStack 2026.1 (Kolla-Ansible `stable/2026.1`, 22.2.1) | server2 controller + network + monitoring, server1/3/4 compute (KVM) | Run **on server2** from venv `~/kolla-venv`, inventory `~/multinode`, config `/etc/kolla/`. Git copies: `ansible/kolla/globals.yml`, `ansible/kolla/multinode`. `passwords.yml` only on server2, never in git |
| OpenStack API / Horizon | `10.1.50.11` (no HAProxy, no keepalived, VIP = server2 IP) | `enable_haproxy: no` |
| server2 network | `eno1` + `veth-lan` in Linux bridge `br-lan` (holds `10.1.50.11/16`, eno1 MAC). `veth-ext` IP-less = `neutron_external_interface` | netplan `virtual-ethernets`, applied with a 180 s auto-rollback timer. Backup `/root/netplan-backup/`, rollback `/root/netplan-rollback.sh`. cloud-init network config disabled |
| Floating IPs | `10.1.50.100-119` | Checked free by ping + ARP. Not reserved yet |
| Test resources | `public` (10.1.50.100-119), `internal` 192.168.100.0/24, `router1`, image `cirros`, flavors incl. `m1.k8s-worker` | `ansible/kolla/init-cloud.sh` (idempotent) |
| OpenStack users | `admin` (Kolla), `noamkux`, `ronco` (Infra team, cloud admin). Project `infra` for team VMs | Created with the CLI on server2, passwords set by a human in Horizon |
| Cinder | not deployed | Second run, on server1 or server3 (~363 GB free each) |
| ESXi 8.0U3e (free) | server5 `10.1.50.14`, host name `server5.localdomain` | NTP `pool.ntp.org`. VT-x enabled in BIOS. Free licence blocks write calls in the vSphere API (`PutUsbScanCodes` etc.) |
| VM `gitlab` | server5, 2 vCPU / 8 GB / 80 GB thin, `10.1.50.16` | Ubuntu 24.04.5 via **autoinstall** (`gitlab-seed.iso` CIDATA on datastore1). User `gitlab` has **no password**: SSH key of NEHORAY-LAP only, passwordless sudo |
| GitLab EE Free `19.6.4-ee.0` | `http://10.1.50.16`, git SSH on port 2222 | `ansible/gitlab.yml` + `templates/gitlab-compose.yml.j2`, Docker Compose in `/srv/gitlab`. **Free tier, no Ultimate** (decided 2026-12-21). Initial root password is in the container at `/etc/gitlab/initial_root_password` for 24 h: read it yourself, never print it into chat or git |

Gotchas found (do not repeat):
- `globals.yml` is passed to Kolla as extra-vars and beats inventory host vars. Never set `network_interface` there; set it per host in `multinode`.
- Kolla prechecks refuse quay.io images unless `--use-test-images` (prechecks only, deploy has no such flag).
- On server2 Kolla runs with `ansible_connection=local`: set `ansible_python_interpreter=/usr/bin/python3` (venv has no docker module).
- The ESXi browser console takes arrow keys and Enter but not typed characters from automation. Use autoinstall for new VMs; the one `yes` confirmation is typed by a human.
- The Ubuntu installer must not reuse an IP: server4 was installed with server3's IP once.

## From the placement proposal (`docs/placement-proposal.md`, @Noam Kux, 2026-12-21)

Rule applied (Nehoray, 2026-12-21): **where the proposal conflicts with our work or decisions, ours stays. Everything that does not conflict is adopted below.**

### Adopted
- **Why tools live on ESXi:** GitLab, Vault and observability stay outside OpenStack on purpose. If the cloud goes down, the code, the secrets and the logs needed to fix it are still there.
- **Resource rules:** each OpenStack compute node keeps ~3 GB for the OS and Kolla agents (~13 GB left for VMs). ESXi keeps ~2 GB (~14 GB left). **RAM is never overcommitted** (a VM that runs out gets killed). CPU may be overcommitted.
- **server5 VM `gitlab`:** 2 vCPU (per the proposal), 8 GB RAM (ours), 80 GB thin disk, IP `10.1.50.16`. GitLab run with Docker Compose, installed by Ansible. Also holds Terraform state.
- **GitLab Runners** in their own VM, Docker executor. Placement still open: server5 RAM is tight, fallback is server4.
- **Edge VM** (NGINX + bastion, 1 vCPU / 1 GB): the single entry point from the LAN into OpenStack and Kubernetes.
- **Kubernetes:** 1 control plane VM + 2 worker VMs, one per compute host. Control plane gets 2 vCPU / 4 GB, workers 2 vCPU / 6 GB.
- **Extra cluster platform:** Argo Rollouts (canary, blue/green), Kyverno (policies, image signature check), Falco (runtime detection), Cosign (image signing in CI), Redis (cache, next to the app's DB), Tempo (traces), ephemeral per-branch environments (= the plan's `review-<mr-id>`).
- **Delivery flow:** push to GitLab → Runner builds, SonarQube scans the code, Trivy scans the image, Cosign signs → push to the registry (Nexus) → Argo CD syncs → Kyverno verifies the signature → Argo Rollouts shifts traffic → Falco and Alloy watch, all visible in Grafana.
- **Network details:** network node NIC in a Linux bridge holding the server IP, veth pair to Neutron's external interface (our server2). MTU 1500 on hosts, 1400 for the Kubernetes CNI. MetalLB in L2 mode gives the ingress IP. Terraform state in GitLab's HTTP backend with locking.
- **Open item added:** confirm the wall jack has no MAC limit or port security, because floating IPs add MAC addresses on the LAN.

### Not adopted (conflict, ours stays)
| Topic | Ours (kept) | Proposal |
|---|---|---|
| OpenStack controller + network | **server2** (decision 0002) | server1 |
| Which hosts are compute | server1, server3, server4 | server2, server3, server4 |
| Switch | Flat VLAN 1 (decision 0001) | Add tagged VLAN 10 for tunnels and storage |
| Vault + monitoring on server5 | One Ubuntu VM `10.1.50.15` with Vault, Prometheus, Grafana (decision 0003) | Separate `vault` and `obs` VMs |
| GitLab RAM | 8 GB | 4 GB |
| Registry | Nexus (plan) | Harbor |
| App database | MongoDB (plan) | PostgreSQL |
| Ingress | Gateway API / maintained controller (plan) | Istio + edge NGINX |
| Metrics backend | Prometheus | Mimir |
| Cinder storage host | Not decided (server1 and server3 have ~363 GB free, server2 135 GB, server4 0) | server1 |

## Where things are

| Path | What |
|---|---|
| `docs/openstack.md` | **OpenStack as built: topology, why each choice, how to operate, gotchas.** Read before touching OpenStack or server2's network |
| `docs/plan.md` | **The 7-day plan: decisions, pairs, day-by-day tasks, risks, definition of done** |
| `docs/placement-proposal.md` | Workload placement proposal (@Noam Kux). What we adopted is in this file, section "From the placement proposal" |
| `docs/git-workflow.md` | **How all teams work in git** (branches, MRs, conflicts, secrets) and the System team section |
| `docs/status.md` | **Who works on what right now.** Claims on servers and tasks. Read first. |
| `docs/servers.md` | Every machine: IP, hardware, OS, role, state |
| `docs/network.md` | LAN, IP plan, switch, open network questions |
| `docs/decisions/` | Decision records, one file each (why we chose X) |
| `docs/log/` | Work log, one file per day per person: `YYYY-MM-DD-<name>.md` |
| `docs/team.md` | Team members, sub-teams, owners |
| `ansible/` | Inventory and playbooks. Run Ansible from inside this folder. `gitlab.yml` = GitLab on Docker Compose, `kolla/` = OpenStack config (runs on server2) |
| `tools/` | `make-esxi-usb.sh` (ESXi USB installer), `esxi-sendkeys.py` (blocked by the free ESXi licence, kept for paid licences) |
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

- Plan days 1-2 done for the System team. Claim on server5 only.
- **OpenStack: UP (2026-12-21).** Day-2 gate passed: `test-vm` reachable from the LAN on floating IP `10.1.50.112`. Horizon `http://10.1.50.11` (user `admin`, password = `keystone_admin_password` in `/etc/kolla/passwords.yml` on server2, read it yourself). CLI on server2: `. ~/kolla-venv/bin/activate; export OS_CLIENT_CONFIG_FILE=/etc/kolla/clouds.yaml OS_CLOUD=kolla-admin`. Next: Kubernetes VMs, then Cinder.
- **GitLab: UP** on `http://10.1.50.16`. Group `do30` with repos application, argo, terraform, system. 8 team accounts (see `docs/team.md`). Next: temporary passwords for users (admins, via UI), Runners VM.
- **server5:** ESXi 8 at `10.1.50.14`. Next VM: `10.1.50.15` for Vault + Prometheus + Grafana.
- Blockers: IP reservations with the network admin, tooling host RAM (see gaps above).

## Stack

Our original target stack, with the plan's choices added. Where the plan changed an item, both are shown.

| Area | Tool |
|---|---|
| Server provisioning | Ansible (repo `infra-ansible`) |
| Private cloud | OpenStack 2026.1 via Kolla-Ansible, KVM, Ubuntu 24.04 hosts |
| Kubernetes | kubeadm (RKE2 was the other option), 3 VMs, one per compute host |
| CNI | Calico (original choice; the plan says "a CNI") |
| LB | MetalLB |
| Ingress | Original: Ingress-NGINX. Plan: Gateway API or another maintained controller, because ingress-nginx was retired in March 2026 |
| Storage | Original: Longhorn or NFS. Plan: Cinder CSI if Cinder runs, otherwise local-path |
| Certificates | cert-manager (original, not in the plan) |
| Image builds | Kaniko or BuildKit (original, not in the plan) |
| CI | Original and the assignment: Jenkins controller + agent. Plan: GitLab CI runners, needs the mentor's written OK; Jenkins is the fallback |
| Source control | Self-hosted GitLab EE, Free tier (no Ultimate), on the ESXi VM `gitlab` |
| CD | Argo CD watching a separate `gitops` repo |
| Registry | Nexus: Docker hosted + Helm repo |
| Secrets | Vault (not dev mode), GitLab CI via JWT auth, pods via Vault Agent Injector or External Secrets Operator |
| Security | SonarQube quality gate, Trivy image scan |
| Observability | Prometheus, Grafana, Loki, Grafana Alloy, Alertmanager |
| Notifications | Slack from GitLab CI, Argo CD, Alertmanager |
| App | Chess App, users, sessions, MongoDB behind one data-access layer (later Postgres) |
| Tests | pytest unit tests + Selenium integration (original), plus smoke and full regression on stg (plan) |
| Environments | Original: dev / stg / main. Plan: `review-<mr-id>` (dev), `stg`, `prod` namespaces in one cluster |
| Branching / versions | GitLab Flow: `feature/*` → `main` → `prod` (leader only). SemVer tags, build once, promote by digest |

## Repos (in GitLab, per the plan)

`infra-ansible`, `chess-app`, `ci-templates`, `gitops`, `docs`. This GitHub repo (`NehorayM/onprem-devops`) is the bootstrap docs repo until GitLab is up; then it moves to the `docs` repo.
