# Network

## LAN facts

| Item | Value |
|---|---|
| LAN | `10.1.0.0/16` (flat) |
| Gateway, DNS, DHCP server | `10.1.0.254` (Fortinet) |
| Search domain / proxy | none / none |
| DHCP range | unknown, ask the network admin |

## IP plan

None of these is reserved yet. Ask the network admin before relying on them.

| Address | Use | State |
|---|---|---|
| `10.1.50.5` | Control laptop (optional static) | not configured |
| `10.1.50.10-12` | server1-3 | in use |
| `10.1.50.13` | server4 | in use |
| `10.1.50.14` | server5 (ESXi host) | in use |
| `10.1.50.15` | Ubuntu VM on server5 (Vault, Grafana) | proposed |
| `10.1.50.16` | gitlab VM on server5 | in use |
| `10.1.50.17-19` | More tooling VMs on server5 if needed (GitLab, Nexus, ...) | proposed |
| `10.1.50.20-29` | MetalLB pool | proposed |
| `10.1.50.100-119` | OpenStack floating IPs | checked free 2026-12-21, in use by OpenStack, NOT reserved yet |

## Kubernetes CIDRs

Pods and services must not overlap the LAN. Defaults 192.168.0.0/16 (Calico) and 10.96.0.0/12 (services) do not overlap `10.1.0.0/16`.

## Switch

- HPE OfficeConnect 1920S 48G 4SFP (JL382A), firmware PD.01.03. Factory reset on 2026-12-20.
- Management: `http://10.1.0.33` (DHCP, may change). User `admin`. Password: ask Nehoray, never in the repo.
- Uplink: wall socket → port 1. Control laptop → port 3. Servers reportedly on ports 5, 7, 9 (not verified).
- All ports in VLAN 1. See `docs/decisions/0001-flat-vlan.md`.
- Before changing any switch setting: claim it in `docs/status.md`, ask, and explain what could break.

## Open questions for the network admin

- [ ] DHCP range of `10.1.0.254`.
- [ ] Reserve `10.1.50.10-15`, `10.1.50.20-29` and a floating IP range.
- [ ] Old blue labels on the servers (`10.1.2.x` style): already assigned addresses?
- [ ] Port to server mapping on the switch (document after checking).
