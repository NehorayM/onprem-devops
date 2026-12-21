# 0003 server5 runs VMware ESXi 8 for Vault and Grafana
- Status: proposed
- Date: 2026-12-21
- Who decided: Nehoray (proposed, team to confirm)

## Context
server5 (HP EliteDesk 800 G2, i5-6500, 16GB) came with an old ESXi 6.7 and no login. The other group approved a reset. The project wants VMware in the stack, plus Vault and Grafana outside OpenStack.

## Decision
Install free ESXi 8.0U3e (Host Client only, no vCenter). Host IP `10.1.50.14`. One Ubuntu 24.04 VM (2 vCPU, 4GB RAM, 40GB disk to start) at `10.1.50.15` running Vault, Prometheus and Grafana.

## Why / alternatives
- Ubuntu directly with KVM: simpler, no Broadcom account, but no VMware experience.
- Keep ESXi 6.7: no credentials, out of support.

## Consequences
- Needs a Broadcom account to download the ISO.
- i5-6500 and the I219-LM NIC are not confirmed supported by ESXi 8. Test by booting the installer, it stops before wiping. Fallback: Ubuntu + KVM.
- If server5 is down, Vault is down. OpenStack keeps running.
