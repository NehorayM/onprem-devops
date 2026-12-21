# Chess App DevOps project: 7-day work plan

Dec 20, 2026 · @Hades · Source of truth for scope, owners and schedule. What we already built and decided on the real servers comes first (see `CLAUDE.md`, "Order of authority").

## Goal and key decisions

By the end of day 7, the Chess App runs in dev, stg and prod on a 3-node Kubernetes cluster that sits on our own OpenStack cloud. Every change reaches the cluster through the pipeline and GitOps, never by hand. The Azure migration is a separate phase after this week.

| Area | Decision |
|---|---|
| Application | Chess App with users, login sessions and MongoDB. All database code goes through one data-access layer, to make the later Postgres migration easier |
| Virtualization | OpenStack on Ubuntu 24.04 with KVM, deployed with Kolla-Ansible. Pin one release and check its support matrix before installing ([support matrix](https://docs.openstack.org/kolla-ansible/2026.1/user/support-matrix)) |
| Kubernetes | kubeadm cluster of 3 VMs, one VM on each physical host, so the cluster still spans 3 machines |
| Source control and CI | Self-hosted GitLab with GitLab CI runners |
| CD | Argo CD watching a separate GitOps repo |
| Registry | Nexus: Docker hosted repo and Helm repo |
| Secrets | Vault. Nothing secret goes in Git |
| Code and image security | SonarQube for static analysis, Trivy for image scanning |
| Observability | Prometheus, Grafana, Loki, with Grafana Alloy collecting logs |
| Notifications | Slack, from GitLab CI, Argo CD and Alertmanager |
| Environments | Three kinds, all namespaces in one cluster: `review-<mr-id>` for each open feature merge request (the dev environments), `stg` as the test environment where regression runs, and `prod` |
| Branching | GitLab Flow, as set out in the approved GitLab Flow document. `feature/*` branches start from `main` and merge back only through merge requests, with no direct pushes. `main` holds what is ready for release, `prod` holds what is live. Only the team leader merges `main` into `prod` |
| Versioning | SemVer Git tags (`v1.2.0`). Images are tagged with the version and the short commit SHA. Build once: prod deploys the exact image digest that passed regression, never a rebuild |
| Promotion | As set out in the approved Pipeline Testing document. Feature merge request: unit tests, then integration (Selenium) and smoke tests in its review environment. Merge to `main`: deploy to stg and run full regression, which marks the build stable or unstable. Only a stable build can be merged into `prod`. After each prod deploy, a smoke test runs on production |

The assignment asks for a Jenkins controller and agent, but we chose GitLab CI. Get the mentor's written OK for this on day 1.

## Teams and ownership

Four pairs each own one area from start to finish. The team leader owns the decisions, the repos and the merges. Names are in `docs/team.md`.

| Pair | Owns | Main repo |
|---|---|---|
| Infra & Platform | Ansible, OpenStack (Kolla-Ansible + KVM), Kubernetes VMs and kubeadm, MetalLB, ingress, persistent storage, GitLab, Nexus | `infra-ansible` |
| App & Test | Chess App, unit tests, Selenium tests, Dockerfile, Helm chart, MongoDB | `chess-app` |
| CI/CD & GitOps | GitLab CI pipeline templates and runners, Argo CD, environment promotion, branch protection, Slack notifications from the pipeline | `ci-templates`, `gitops` |
| Sec & Obs | Vault and how secrets reach pods and CI, SonarQube, Trivy, Prometheus, Grafana, Loki, Alloy, alerts to Slack | `gitops` (platform apps folder) |
| Team leader | Repos, merge approvals, decisions, docs, daily sync, unblocking | `docs` |

Slack, Prometheus, Loki and Nexus weren't on the whiteboard. They're assigned above.

## Day-by-day plan

Each day ends with a checkpoint the whole team can see working. If a checkpoint slips, the fallbacks in the risks section kick in the next morning.

### Day 1: foundations and GitLab
Checkpoint: GitLab is up, every repo exists, and every pair has pushed its first commit.

- [ ] Leader: run the kickoff, publish the decisions above, get the mentor's OK for GitLab CI
- [ ] Leader: create the GitLab group, the 5 repos, protected main branches and merge request rules, and a prod branch that only the leader can merge into
- [ ] Infra & Platform: write the Ansible inventory and a base role for users, SSH keys, packages, NTP and firewall, then run it on every server
- [ ] Infra & Platform: write the network plan: IP ranges, OpenStack provider and internal networks, which host is the controller
- [ ] Infra & Platform: install GitLab with Ansible on the tooling host, outside OpenStack
- [ ] App & Test: choose the framework, scaffold the Chess App, build register, login and sessions, run MongoDB in docker-compose
- [ ] CI/CD & GitOps: write the pipeline design (stages, triggers, which branch deploys where) and register the first GitLab runner
- [ ] Sec & Obs: install Vault on the tooling host (initialized and unsealed, not dev mode) and SonarQube, and plan the secret paths for each environment

### Day 2: OpenStack and the first pipeline
Checkpoint: OpenStack launches a test VM, and the app's pipeline builds and pushes an image to Nexus.

- [ ] Infra & Platform: deploy OpenStack with Kolla-Ansible (controller on one host, compute on all three), then launch and reach a test VM
- [ ] Infra & Platform: install Nexus with Ansible and create the Docker hosted repo and the Helm repo
- [ ] App & Test: build the chess game logic, save games to MongoDB, write unit tests for the game and user logic
- [ ] CI/CD & GitOps: pipeline stages: lint, unit tests, build image, push to Nexus
- [ ] Sec & Obs: add the SonarQube stage with a quality gate and the Trivy image scan stage
- [ ] Sec & Obs: let GitLab CI read secrets from Vault (JWT auth), starting with the Nexus credentials

### Day 3: Kubernetes and Argo CD
Checkpoint: `kubectl get nodes` shows 3 Ready nodes, and Argo CD syncs a test app.

- [ ] Infra & Platform: create 3 VMs in OpenStack with Ansible, one per physical host, and build the cluster with kubeadm and a CNI
- [ ] Infra & Platform: add MetalLB, an ingress or Gateway API controller, and a storage class (Cinder CSI if Cinder is running, otherwise local-path). Don't use ingress-nginx: it was retired in March 2026 ([announcement](https://kubernetes.io/blog/2025/11/11/ingress-nginx-retirement/))
- [ ] App & Test: write a multi-stage Dockerfile that runs as non-root, write the Helm chart, run the Selenium tests against docker-compose
- [ ] CI/CD & GitOps: install Argo CD and lay out the gitops repo with one folder per environment for dev, stg and prod
- [ ] Sec & Obs: deploy Prometheus, Grafana, Loki and Alloy through Argo CD
- [ ] Sec & Obs: connect Vault to Kubernetes with the Vault Agent Injector or External Secrets Operator

### Day 4: first end-to-end deploy to dev
Checkpoint: a feature merge request gets its own review environment with its tests running there, and a merge to main reaches stg with no manual steps. Slack shows each result.

- [ ] CI/CD & GitOps: add the job that bumps the image tag in the gitops repo, send Slack notifications from the pipeline and from Argo CD
- [ ] CI/CD & GitOps: review environments: each feature merge request deploys to its own `review-<mr-id>` namespace, runs unit tests, then integration (Selenium) and smoke tests against it, and is deleted when the merge request is merged or closed. Use one tool for this, either GitLab environments (`on_stop`, `auto_stop_in`) or an Argo CD ApplicationSet with the Pull Request generator, not both
- [ ] CI/CD & GitOps: run SonarQube and Trivy in the merge request pipeline, before anything deploys to the review environment
- [ ] Infra & Platform: let the cluster pull from Nexus (registry credentials and the CA trusted by containerd), run MongoDB with persistent storage
- [ ] App & Test: read database credentials from the Vault-provided secret, add health, readiness and `/metrics` endpoints
- [ ] Sec & Obs: build dashboards for the app, nodes and cluster, write alert rules, route Alertmanager to Slack

### Day 5: stg, prod and tests in the pipeline
Checkpoint: the same image digest goes review → stg → prod, a failed regression blocks prod, and a smoke test runs on production.

- [ ] CI/CD & GitOps: after each merge to main, run the full regression suite on stg and mark the build stable or unstable. A failure opens a GitLab issue and sends a Slack alert
- [ ] CI/CD & GitOps: block unstable builds from prod. A job in the main → prod merge request asks the GitLab API whether this commit passed regression on main, and the merge check requires a successful pipeline. Branch protection lets only the leader merge into prod
- [ ] CI/CD & GitOps: promote to prod by image digest, and run a smoke test on production after each release
- [ ] App & Test: write the full regression suite and the smoke tests, fix the bugs they find
- [ ] Sec & Obs: make SonarQube and Trivy fail the build on agreed thresholds, write a Vault policy for each environment
- [ ] Infra & Platform: drain a node and reboot a host, then check that the app and the data survive. Re-run every playbook to prove it's idempotent

### Day 6: hardening and documentation
Checkpoint: every repo has a README and a runbook, and the failure drills pass.

- [ ] All pairs: close the gaps from day 5, write your pair's README and runbook
- [ ] All pairs: failure drills: kill a pod, break a build, make sure an alert reaches Slack
- [ ] Leader: draw the final architecture diagram, write the main README that links everything

### Day 7: demo
Checkpoint: a live change goes from merge request to prod in front of the mentor.

- [ ] Leader: freeze the code by midday. After that, only fixes go in
- [ ] All pairs: rehearse the demo once start to finish, with each pair presenting its own area
- [ ] All pairs: present

## Dependencies and critical path

The critical path runs through the Infra & Platform pair for days 1 to 3, then through CI/CD for days 4 and 5. App & Test and Sec & Obs can slip a little without moving the demo. OpenStack by day 2 is the gate every later day depends on.

The tooling host (GitLab, Nexus, Vault, SonarQube) has to be up before anyone's work reaches a pipeline. The cluster has to be up before Argo CD, monitoring or the app can run on it. If OpenStack misses the day 2 gate, the fallback in the risks section keeps days 3 to 7 on schedule.

## Risks and fallbacks

The biggest risk is OpenStack. Everything after day 2 sits on top of it, so it gets a hard time box.

| Risk | Warning sign | Fallback |
|---|---|---|
| OpenStack isn't working in time | No reachable test VM by the end of day 2 | Day 3 morning: build Kubernetes with kubeadm directly on the 3 hosts, or on plain KVM VMs made with Ansible. OpenStack becomes a stretch goal for day 6 |
| GitLab is late and blocks everyone | Not up by the middle of day 1 | Pairs commit locally and push when it's ready. Infra puts GitLab ahead of everything else on day 1 |
| Nowhere outside OpenStack to run the tooling | Only 3 servers, all used as OpenStack hosts | Ask the mentor for a 4th machine on day 1. Without one, GitLab, Nexus, Vault and SonarQube need a host that isn't an OpenStack compute node |
| Mentor rejects GitLab CI | No sign-off on day 1 | Jenkins controller and agent on the tooling host on day 2, running the same stages |
| Cluster can't pull from Nexus | Image pull errors on day 4 | Make an internal CA on day 2 and push it to every node with Ansible |
| Vault is sealed after a reboot | Pods and pipeline jobs can't read secrets | Unseal steps in the runbook. The leader and the Sec & Obs pair hold the unseal keys |
| A pair is stuck waiting for another pair | Idle for half a day | Every pair keeps a local stand-in (docker-compose, kind) and works against it until the real piece is ready |
| Smoke test fails on production | Red smoke job after a release | Revert the main → prod merge so Argo CD syncs back to the last good image digest, or run `argocd app rollback`. Decide which one on day 4 and write it in the runbook |

## How we work

A 15-minute sync every morning and a demo of the day's checkpoint every evening keep the 4 pairs in step.

**Daily rhythm**
- Morning sync, 15 minutes: each pair says what got done, what's next and what's blocking it
- Evening checkpoint: each pair shows that day's checkpoint working, not just a description of it
- Blockers go to the leader straight away, not at the next sync

**Definition of done.** A task is done when all of these are true:
- It's merged to main through a merge request the leader approved
- It was created by code (Ansible, Helm, CI config, manifests), not by hand
- It still works after a re-run or a restart
- No secret is in Git
- The repo's README says how to run it and how to check that it works

**Documentation checklist for day 6**
- [ ] Main README: architecture diagram, links to every repo, how to demo
- [ ] infra-ansible: server inventory, network plan, OpenStack and cluster rebuild steps
- [ ] chess-app: how to run locally, how to run the tests, data-access layer notes for the Postgres migration
- [ ] ci-templates: pipeline stages, triggers, branching and versioning rules
- [ ] gitops: environment layout, how promotion to stg and prod works
- [ ] Sec & Obs runbook: Vault unseal, secret paths, dashboards, alert rules
- [ ] Decisions log: each big decision, the date it was made and the reason
