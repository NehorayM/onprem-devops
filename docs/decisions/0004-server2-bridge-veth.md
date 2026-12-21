# 0004 server2 single NIC: Linux bridge + veth pair for Neutron
- Status: accepted
- Date: 2026-12-21
- Who decided: Nehoray

## Context
Kolla-Ansible's network node needs an IP-less interface for Neutron's external bridge. server2 (controller + network) has one NIC, `eno1`.

## Decision
`eno1` and `veth-lan` go into Linux bridge `br-lan`, which holds server2's IP `10.1.50.11/16` and eno1's MAC. The other end of the veth pair, `veth-ext`, has no IP and is `neutron_external_interface`. Configured with netplan `virtual-ethernets`. server2's `network_interface` in Kolla is `br-lan`.

## Why / alternatives
- USB network adapter: cleaner, but not available today.
- VLAN on the switch: rejected (decision 0001).

## Consequences
- Applied with a 180 s auto-rollback timer and verified. Backup `/root/netplan-backup/`, rollback script `/root/netplan-rollback.sh`.
- cloud-init network config is disabled on server2 so it does not overwrite the bridge.
- A USB adapter later can replace `veth-ext` without moving the server IP.
