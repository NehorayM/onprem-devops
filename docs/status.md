# Status board

Read this before you change anything. Pull first (`git pull`), then edit, then commit and push right away, so others see your claim.

## Claims (who is changing what right now)

One row per claim. Remove the row when you are done (`/release`). A claim older than one day without activity may be taken after asking its owner.

| Resource | Owner | Since | Doing |
|---|---|---|---|
| server5 | nehoray | 2026-12-21 | ESXi 8 up. Next: datastore check, Ubuntu VM for Vault + Grafana |
| server1, server2, server3, server4, openstack | nehoray | 2026-12-21 | Kolla-Ansible deploy (server2 controller+network, 1/3/4 compute), server2 network change |

Resources: `server1` … `server5`, `switch`, `ansible/`, `openstack`, `vault`, `gitlab`, or any service name.

## Next up (unclaimed)

- [ ] Day 1: Ansible base role (users, SSH keys, packages, NTP, firewall) on server1-4.
- [ ] Get a USB network adapter for server2 (second NIC for Kolla-Ansible).
- [ ] Day 1: network plan for OpenStack (provider + internal networks, floating IPs).
- [ ] Decide which tooling services fit on server5 (16GB).
- [ ] Ask the network admin the questions in `docs/network.md`.
- [ ] Prepare Kolla-Ansible config (`globals.yml`, multinode inventory). Decide the deploy host.
- [ ] Decide the OpenStack storage layout (Cinder on LVM? which server?).
- [ ] Apply pending updates on server1-3 (needs team OK).

## Blocked

- Kolla-Ansible deploy: waiting for the second NIC on server2.
