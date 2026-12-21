# 0003 server5 runs VMware ESXi 8 as the tooling host, no vCenter
- Status: accepted
- Date: 2026-12-21
- Who decided: Nehoray

## Context
server5 (HP EliteDesk 800 G2, i5-6500, 16GB) came with an old ESXi 6.7 and no login. The other group approved a reset. The plan (`docs/plan.md`) needs a tooling host outside OpenStack, and the team wants VMware in the stack.

## Decision
Install free ESXi 8.0U3e, managed through the Host Client in the browser. **No vCenter.** Host IP `10.1.50.14`. One Ubuntu 24.04 VM at `10.1.50.15` (2 vCPU, 4GB RAM, 40GB disk to start) with Vault, Prometheus and Grafana. Other tooling VMs from the plan only if RAM allows.

## Why / alternatives
- vCenter: free ESXi cannot join vCenter (needs a paid or evaluation licence), and the vCenter appliance itself needs ~14GB RAM. server5 has 16GB in total. Rejected.
- ESXi on server2: would lose the only SSD and 6-core host from OpenStack. Rejected.
- Ubuntu + KVM on server5: simpler, but no VMware. Kept as fallback.

## Consequences
- ISO downloaded with a personal Broadcom account.
- i5-6500 and the I219-LM NIC are not confirmed supported by ESXi 8. The installer warns or stops before wiping. Fallback: Ubuntu + KVM.
- 16GB is not enough for GitLab, Nexus, SonarQube and Vault together. See gaps in `CLAUDE.md`.
- If server5 is down, Vault and the tooling are down. OpenStack keeps running.
