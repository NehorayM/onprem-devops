# 0002 OpenStack with Kolla-Ansible on Ubuntu 24.04
- Status: accepted
- Date: 2026-12-20
- Who decided: Nehoray (project requires OpenStack)

## Context
The project requires OpenStack, with Kubernetes running in VMs on top. Servers were first installed with Ubuntu 26.04.

## Decision
Reinstall server1-3 with Ubuntu Server 24.04.5 and deploy OpenStack 2026.1 with Kolla-Ansible. server2 = controller + network node, server1 and server3 = compute.

## Why / alternatives
- Kolla-Ansible 2026.1 supports Ubuntu 24.04 hosts, not 26.04. Minimum: 2 NICs, 8GB RAM, 40GB disk.
- Canonical Sunbeam needs 32GB RAM per node for multi-node. Too much.
- OpenStack-Ansible supports 26.04 but is more complex.

## Consequences
- server2 needs a second NIC (USB adapter).
- RAM is tight (~48GB total on 3 nodes) for OpenStack plus Kubernetes VMs plus the full stack.
- `ansible/prepare.yml` is only for the future Kubernetes VMs.
