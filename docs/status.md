# Status board

Read this before you change anything. Pull first (`git pull`), then edit, then commit and push right away, so others see your claim.

## Claims (who is changing what right now)

One row per claim. Remove the row when you are done (`/release`). A claim older than one day without activity may be taken after asking its owner.

| Resource | Owner | Since | Doing |
|---|---|---|---|
| server5 | nehoray | 2026-12-21 | ESXi 8 up. Next: datastore check, Ubuntu VM for Vault + Grafana |

Resources: `server1` … `server5`, `switch`, `ansible/`, `openstack`, `vault`, `gitlab`, or any service name.

## Next up (unclaimed)

- [ ] Day 1: Ansible base role (users, SSH keys, packages, NTP, firewall) on server1-4.
- [ ] Day 1: network plan for OpenStack (provider + internal networks, floating IPs).
- [ ] Decide which tooling services fit on server5 (16GB).
- [ ] Ask the network admin the questions in `docs/network.md`.
- [ ] OpenStack round 2: Cinder (LVM on server1 or server3), TLS for the APIs.
- [ ] Create the Kubernetes VMs in OpenStack (1 control plane + 2 workers, flavor m1.k8s-worker).
- [ ] Build our own Kolla images (kolla-build) into our registry instead of quay.io test images.
- [ ] Decide the OpenStack storage layout (Cinder on LVM? which server?).
- [ ] Apply pending updates on server1-3 (needs team OK).

## Blocked

- None.
