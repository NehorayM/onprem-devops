# 0001 Servers stay in one flat VLAN 1
- Status: accepted
- Date: 2026-12-20
- Who decided: Nehoray

## Context
Idea was to move server ports 5, 7, 9 to their own VLAN.

## Decision
All ports stay in VLAN 1.

## Why / alternatives
A separate VLAN without routing on the gateway would cut the servers off from the gateway, the internet and SSH. We do not control the Fortinet gateway.

## Consequences
Servers share the broadcast domain with the classroom LAN. Revisit only with the network admin.
