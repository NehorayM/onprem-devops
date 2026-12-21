# Workload placement and resources (proposal)

Dec 21, 2026 · @Noam Kux · Saved for reference. Status: **partly adopted**.

What was adopted and what was not is in `CLAUDE.md`, section "From the placement proposal". Where this proposal conflicts with our verified work or earlier decisions, ours stays (rule in `CLAUDE.md`, "Order of authority").

## Facts in the original that were already out of date (2026-12-21)

| Original said | Real state |
|---|---|
| server4 IP TBD, conflict with server3 | Fixed: server4 is `10.1.50.13` |
| server4 has a second 465 GB disk (sdb) | No. sdb was the WD USB install drive. server4 has one Toshiba 466 GB disk, fully used by the root LV |
| server5 IP and disk TBD | `10.1.50.14`, Toshiba DT01ACA0 466 GB, datastore1 337 GB |
| Confirm ESXi 8 detects the I219-LM on server5 | Confirmed, works |
| Get admin access to the switch | Already have it (Nehoray) |
| server1 is controller | Not adopted: server2 stays controller + network (decision 0002) |

## Summary of the original

- 5 servers: 4 OpenStack (Kolla-Ansible), 1 ESXi for management tools. Kubernetes on OpenStack VMs.
- GitLab, Vault and observability run outside OpenStack on purpose: if the cloud goes down, the code, the secrets and the logs needed to fix it are still available.
- VMs outside the cluster: edge (NGINX + bastion), Harbor, SonarQube on OpenStack; GitLab, GitLab Runners, Vault, observability on ESXi.
- Kubernetes: 1 control plane, 2 workers. Platform: ArgoCD, Argo Rollouts, Istio (ambient), cert-manager, Kyverno, Falco, Alloy, External Secrets Operator. Workloads: web app, PostgreSQL, Redis, ephemeral environments.
- Resource rules: each compute node keeps ~3 GB for OS and OpenStack agents (~13 GB for VMs). ESXi keeps ~2 GB (~14 GB for VMs). RAM is not overcommitted; CPU is (Nova default).
- Original VM sizes: k8s-ctl 2 vCPU/4 GB, k8s-worker-1/2 2 vCPU/6 GB each, harbor 2/3 GB + 100 GB Cinder, edge 1/1 GB, sonar 2/3 GB + 20 GB Cinder, gitlab 2/4 GB, ci 2/3 GB, vault 1/1 GB, obs 2/4 GB.
- Delivery flow: push to GitLab → Runner builds, scans, signs with Cosign → push to registry → ArgoCD syncs → Kyverno verifies the signature → Argo Rollouts shifts traffic → Falco and Alloy watch, everything in Grafana.
- Network: one NIC per server. VLAN 1 untagged = building LAN (SSH, APIs, Horizon, floating IPs). VLAN 10 tagged on server ports only, not on the uplink = VM tunnel traffic and Cinder storage. Network node: NIC in a bridge `br-lan` holding the server IP, veth pair to Neutron's external interface. MTU 1500 on hosts, 1400 for the Kubernetes CNI. MetalLB L2 for the ingress IP. Terraform state in GitLab's HTTP backend with locking.
- Open items: confirm the wall jack has no MAC limit or port security (floating IPs add MAC addresses); reserve static IPs (Kolla VIP, 4-6 floating IPs, server5 VMs).
