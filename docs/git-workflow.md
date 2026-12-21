# Team git work guide

How every team works together in git. Follows `docs/plan.md` (GitLab Flow, merge requests, leader merges to `prod`).
Until self-hosted GitLab is up, this GitHub repo (`NehorayM/onprem-devops`) is the only shared repo. "Merge request" (MR) below means a pull request on GitHub until then.

## 1. Repos and who owns them

| Repo | Owner team | What lives there |
|---|---|---|
| `onprem-devops` (this one, later `docs`) | Leader + everyone | Plan, decisions, status board, logs, server facts |
| `infra-ansible` | System team / Infra & Platform | Inventory, Ansible roles, Kolla-Ansible config, switch and VMware notes, kubeadm |
| `chess-app` | App & Test | App code, tests, Dockerfile, Helm chart |
| `ci-templates` | CI/CD & GitOps | Shared GitLab CI templates |
| `gitops` | CI/CD & GitOps (+ Sec & Obs in `platform/`) | What Argo CD deploys, one folder per environment |

You may open an MR in any repo. Only the owner team reviews it, and the leader merges.

## 2. Branches

```
feature/<team>-<topic>  ──MR──►  main  ──MR (leader only)──►  prod
```

| Branch | Meaning | Who writes |
|---|---|---|
| `main` | Ready for release. Deploys to `stg` | Nobody pushes directly. Only through MRs |
| `prod` | What is live. Deploys to `prod` | Only the leader, only by MR from `main` |
| `feature/<team>-<topic>` | Your work | You |
| `fix/<team>-<topic>` | Bug fix | You |

Team short names for branches: `sys`, `infra`, `app`, `cicd`, `secobs`, `lead`.
Examples: `feature/sys-kolla-globals`, `feature/app-login-page`, `fix/cicd-trivy-threshold`.

One branch = one topic. Keep it short-lived: merge within 1-2 days, or split it.

## 3. The daily loop, step by step

```bash
# 1. start from fresh main
git switch main
git pull --rebase

# 2. new branch for one topic
git switch -c feature/sys-base-role

# 3. work, then commit small steps
git add <files>
git commit -m "ansible: add base role for NTP and packages"

# 4. before pushing, catch up with main
git fetch origin
git rebase origin/main          # fix conflicts if any, then: git rebase --continue

# 5. push your branch
git push -u origin feature/sys-base-role
```

6. Open an MR to `main`. Fill in the template (what, which hosts, how tested).
7. CI must be green. One reviewer from the owner team approves. The leader merges.
8. After the merge, delete the branch and go back to step 1.

Exception: `docs/status.md` (claims) and `docs/log/` may be committed straight to `main` in this repo, because claims must be visible right away.

## 4. Commit messages

Format: `<area>: <what changed>`, present tense, under ~70 characters.

| Area | Example |
|---|---|
| `ansible` | `ansible: add server4 to compute group` |
| `kolla` | `kolla: set neutron_external_interface on server2` |
| `switch` | `switch: document port to server map` |
| `vmware` | `vmware: add Vault VM sizing` |
| `app`, `helm`, `ci`, `gitops`, `docs` | `ci: add Trivy stage` |
| `claim` / `release` | `claim: server2 (nehoray)` |

No secrets, passwords or tokens in commit messages either.

## 5. Merge request rules

- Title like a commit message. Description: what, why, which hosts or environments, how you tested.
- Small MRs: under ~300 changed lines when possible.
- Reviewer checks: it works, no secrets, docs updated, it was done by code (not by hand).
- Changes that touch another team's area need a reviewer from that team too.
- Resolve every review comment before merge.
- **Definition of done** (from the plan): merged through an approved MR, created by code, survives a re-run or restart, no secret in git, README says how to run and check it.

## 6. Conflicts

- Rebase on `origin/main` often (at least every morning). Small branches rarely conflict.
- On conflict: open the file, keep the right parts, remove the `<<<<<<<` `=======` `>>>>>>>` markers, then `git add <file>` and `git rebase --continue`.
- Not sure whose change is right? Ask the other author before resolving. Never delete someone else's work to make the conflict go away.
- Never `git push --force` to `main` or `prod`. On your own branch after a rebase use `git push --force-with-lease`.

## 7. Shared servers and services: claim first

Git cannot stop two people from changing the same server at the same time. The status board does.

1. `git pull`, add your row in `docs/status.md`, commit and push (or `/claim` in Claude Code).
2. Do the work.
3. `/log`, then remove your row (`/release`).

## 8. Secrets

- Never in git. Not in code, values files, `.env`, logs, screenshots or commit messages.
- Local only: `secrets/` (git-ignored). Shared: Vault, once it is up. Until then, hand over in person.
- Committed a secret by mistake? Tell the leader now and rotate it. Deleting the commit is not enough.

## 9. Versions and releases

- SemVer tags on `main`: `v1.2.0`. Images tagged with the version and the short commit SHA.
- Build once. `prod` gets the exact image digest that passed regression on `stg`.
- Only the leader merges `main` → `prod`, and only for a build marked stable.

## 10. Working with Claude Code

- Open Claude Code at the repo root. It loads `CLAUDE.md` (shared) and your `CLAUDE.local.md` (personal, git-ignored).
- Session: `/start` → `/claim` → work → `/log` → `/release` → `/handoff`.
- Shared limits in `.claude/settings.json`: no reading `secrets/`, no force push, asks before `git push`, `ssh`, `ansible-playbook`, `kolla-ansible`.
- Claude prepares changes, runs read-only checks and writes docs. A human approves every push, merge and change to a real server, and types every password.

## 11. System team

**Members:** Nehoray (`nehoray`) + Claude Code.
**Owns:** Ansible, the switch, Ubuntu Server on the physical hosts, VMware ESXi (server5), OpenStack (Kolla-Ansible).
**Branch prefix:** `feature/sys-…`. **Repo:** `infra-ansible` (until GitLab is up: `ansible/` in this repo).

### What belongs to the System team

| Area | Scope | Where it is documented |
|---|---|---|
| Ubuntu Server | Install, static IP, SSH keys, sudo, updates, disks/LVM on server1-4 | `docs/servers.md` |
| Ansible | Inventory, base role (users, keys, packages, NTP, firewall), every playbook | `ansible/` |
| Switch | HPE 1920S config, VLANs, port map, firmware. Password never in git | `docs/network.md` |
| VMware | ESXi 8 on server5, datastore, vSwitch, VMs (Vault, Grafana) | `docs/servers.md`, decision 0003 |
| OpenStack | Kolla-Ansible config, networks, floating IPs, images, flavors, the Kubernetes VMs | `docs/decisions/0002-*`, later `infra-ansible/kolla/` |

Kubernetes, MetalLB, ingress, storage, GitLab and Nexus stay with Infra & Platform as in the plan, unless the leader moves them.

### How the System team changes a server

1. **Claim** the host in `docs/status.md`.
2. **Write it as code**: an Ansible task or role, never a manual-only fix. If something had to be done by hand (installer screens, BIOS, ESXi console, switch web UI), write the exact steps in the log.
3. **Dry run** on one host: `ansible-playbook site.yml --limit server1 --check --diff`.
4. **Run** on one host, check, then the rest: `--limit server1`, then without `--limit`.
5. **Run again** to prove it is idempotent (`changed=0`).
6. **Log, update docs, release.**

### Split of work: Nehoray and Claude

| Nehoray | Claude |
|---|---|
| Decides, approves pushes and merges | Writes playbooks, configs, docs, runbooks |
| Types every password (sudo, ESXi root, switch, Broadcom) | Runs read-only checks (`ping`, `ansible -m setup`, `--check`) |
| Physical work: cables, USB, BIOS, installer screens | Builds install media, verifies checksums |
| Approves anything destructive (wipe, reinstall, VLAN change) | States what will be lost before any destructive step |
| Talks to the network admin and the leader | Keeps `docs/servers.md`, `network.md`, `status.md` and logs current |

### Rules that only the System team needs

- Switch: claim `switch`, explain what could break, change one thing, verify all servers still answer, save the config.
- Never change a VLAN or the management IP of the switch without a console or direct-cable fallback ready.
- Network changes on a server: use `netplan try` (auto-rollback in 120 s).
- OpenStack: pin Kolla-Ansible 2026.1, keep `globals.yml` and the inventory in git, `passwords.yml` never in git.
- ESXi: no vCenter. Record every VM (name, vCPU, RAM, disk, IP) in `docs/servers.md`.

## 12. Cheat sheet

```bash
git switch main && git pull --rebase          # start of day
git switch -c feature/<team>-<topic>          # new work
git add -p && git commit -m "<area>: <what>"  # commit (review each hunk)
git fetch origin && git rebase origin/main    # catch up
git push -u origin HEAD                       # publish branch
git push --force-with-lease                   # only on your own branch, after a rebase
git log --oneline --graph -15                 # see history
git stash / git stash pop                     # park unfinished work
```
