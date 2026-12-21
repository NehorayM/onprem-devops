# Decision records

One file per decision: `NNNN-short-name.md`. Never rewrite an accepted one; write a new record that replaces it.

Template:

```markdown
# NNNN Title
- Status: proposed | accepted | replaced by NNNN
- Date: YYYY-MM-DD
- Who decided:

## Context
What problem, what limits.

## Decision
What we chose.

## Why / alternatives
What else we looked at and why not.

## Consequences
What this forces or breaks.
```

| # | Decision | Status |
|---|---|---|
| 0001 | Servers stay in one flat VLAN 1 | accepted |
| 0002 | OpenStack with Kolla-Ansible on Ubuntu 24.04 | accepted |
| 0003 | server5 runs VMware ESXi 8 as tooling host, no vCenter | accepted |
| 0004 | server2 single NIC: Linux bridge + veth pair for Neutron | accepted |
