# OpenStack: as built, why, and how to operate it

Read this before touching OpenStack, server2's network, or anything in `ansible/kolla/`.
State as of 2026-12-21. Verified, not planned. If reality changes, update this file in the same commit.

## TL;DR for an agent

- OpenStack 2026.1, deployed with Kolla-Ansible, **runs from server2**, not from a laptop.
- server2 = controller + network + monitoring. server1, server3, server4 = compute (KVM).
- API and Horizon: `http://10.1.50.11` (no HAProxy, no VIP). Domain `default`.
- server2's IP lives on Linux bridge `br-lan`. **Never touch `br-lan`, `veth-lan`, `veth-ext` or `/etc/netplan/` on server2 without a rollback timer and your human's yes.** Breaking it cuts SSH to the controller and all floating-IP traffic.
- Floating IPs: `10.1.50.100-119` on the building LAN. Not reserved with the network admin.
- Secrets live only on server2: `/etc/kolla/passwords.yml`, `/etc/kolla/clouds.yaml` (mode 600). Never print, copy or commit them.
- Claim `openstack` (and the hosts) in `docs/status.md` before any change.

## Topology

```
                 building LAN 10.1.0.0/16, gw 10.1.0.254 (flat VLAN 1)
                                   │
        ┌──────────────┬───────────┴──────────┬──────────────┐
     server1        server2                server3        server4
  enp0s31f6 .10   br-lan .11               eno1 .12       eno1 .13
   compute        controller+network        compute        compute
                  ├─ eno1 (in br-lan)
                  ├─ veth-lan (in br-lan) ══ veth-ext → OVS br-ex (physnet1)
                  └─ L3 / DHCP / metadata agents
```

- Tenant traffic between hosts: VXLAN over each host's management interface.
- External traffic (floating IPs, SNAT) exits **only through server2**: VM → router1 (L3 agent on server2) → br-ex → veth-ext → veth-lan → br-lan → eno1 → switch.

## Decisions and why

| Decision | Why | Record |
|---|---|---|
| OpenStack at all | Project requirement: Kubernetes runs in VMs on our own cloud | `docs/plan.md` |
| Kolla-Ansible | Containerized, repeatable, config in files. Sunbeam needs 32 GB/node (we have 16). OpenStack-Ansible too heavy for a 7-day sprint | decision 0002 |
| Ubuntu 24.04 hosts | Kolla 2026.1 supports 24.04, not 26.04. Servers were reinstalled | decision 0002 |
| `stable/2026.1` branch, pinned | Reproducible reinstall | this file |
| server2 controller + network | Only SSD (NVMe) and 6 cores; MariaDB/RabbitMQ need fast disk. Placement proposal suggested server1; ours stays | decision 0002, `CLAUDE.md` |
| Deploy host = server2 | Laptop has Python 3.10, server2 has 3.12; runs survive laptop disconnects (nohup + log) | this file |
| Bridge + veth instead of a 2nd NIC | One NIC per server; switch VLANs rejected (0001); no USB NIC available | decision 0004 |
| No HAProxy / keepalived | Single controller: nothing to balance, saves RAM and an IP | `ansible/kolla/globals.yml` |
| Open vSwitch ML2 | Kolla default, simplest to debug | globals |
| `enable_neutron_provider_networks: no` | Only the network node needs the external interface; computes use VXLAN | globals |
| Cinder off | Hit the day-2 gate first. Round 2 on server1 or server3 (~363 GB free each) | `docs/status.md` |
| Fluentd off | Logs go to our own Loki/Grafana later; saves RAM | globals |
| ProxySQL off | One MariaDB | globals |
| Upstream quay.io images | Fast. Kolla calls them test images; prod should build its own (kolla-build) into our registry | open item |
| Floating IPs `10.1.50.100-119` | Same flat LAN, reachable from every lab machine. Checked free by ping + ARP | `docs/network.md` |

## Where things are

| What | Where |
|---|---|
| Kolla venv | server2 `~/kolla-venv` (kolla-ansible 22.2.1, ansible-core 2.20) |
| Inventory used by Kolla | server2 `~/multinode`, git copy `ansible/kolla/multinode` |
| Globals | server2 `/etc/kolla/globals.yml`, git copy `ansible/kolla/globals.yml` |
| Passwords | server2 `/etc/kolla/passwords.yml` only |
| Admin credentials for CLI | server2 `/etc/kolla/clouds.yaml`, cloud name `kolla-admin` |
| First cloud objects | `ansible/kolla/init-cloud.sh` (idempotent), copy on server2 `~/init-cloud.sh` |
| Run logs | server2 `~/kolla-bootstrap.log`, `~/kolla-prechecks.log`, `~/kolla-deploy.log`, `~/kolla-postdeploy.log` |
| server2 network rollback | `/root/netplan-backup/50-cloud-init.yaml`, `/root/netplan-rollback.sh` |
| Temporary user passwords | Nehoray's laptop `secrets/openstack-temp-passwords.txt` (delete after sending) |

## Services running

- Core: Keystone, Glance, Placement, Nova (api, scheduler, conductor, novncproxy, compute on 1/3/4), Neutron (OVS agent everywhere; L3, DHCP, metadata on server2), Heat, Horizon.
- Infra: MariaDB, RabbitMQ, Memcached (server2), Open vSwitch (all), kolla-toolbox, cron (all).
- Many other roles appear in Kolla's logs (ironic, ceph, opensearch...): they are skipped, not installed.

## Cloud objects (created by `init-cloud.sh`)

| Object | Value |
|---|---|
| External network | `public`, flat, `physnet1`, subnet `public-subnet` 10.1.0.0/16, gw 10.1.0.254, pool 10.1.50.100-119, no DHCP |
| Tenant network | `internal` 192.168.100.0/24, DNS 10.1.0.254 |
| Router | `router1`, gateway on `public`, interface on `internal-subnet` |
| Image | `cirros` (0.6.3), test only |
| Flavors | m1.tiny (1/512M/1G), m1.small (1/2G/20G), m1.medium (2/4G/40G), m1.k8s-worker (2/6G/40G) |
| Security | admin project's `default` SG allows ICMP and TCP 22 |
| Keypair | `server2-key` (server2's deploy key) |
| Test VM | `test-vm` in project `admin`, floating IP `10.1.50.112`. Do not delete: it is the health check |

## Projects and users

| User | Roles | Who |
|---|---|---|
| `admin` | admin everywhere | Kolla built-in, System team |
| `noamkux`, `ronco` | admin on project `admin` (= cloud admin), admin + member on `infra` | Infra team |

- Team VMs (Kubernetes etc.) go in project `infra`.
- Create users without a password; a human sets a temporary one (`tools/openstack-temp-passwords.sh <user>`), saved only to `secrets/`. Keystone does not force a change: tell the user to change it in Horizon.

## How to operate

Everything below runs **on server2** (`ssh server2@10.1.50.11`).

```bash
# CLI
. ~/kolla-venv/bin/activate
export OS_CLIENT_CONFIG_FILE=/etc/kolla/clouds.yaml OS_CLOUD=kolla-admin
openstack compute service list
openstack network agent list
openstack server list --all-projects

# Health check (end to end)
ping -c2 10.1.50.112

# Change config: edit the git copy, push it to server2, then reconfigure
#   laptop: edit ansible/kolla/globals.yml → scp to server2:/etc/kolla/globals.yml
kolla-ansible reconfigure -i ~/multinode            # optionally -t <service>

# Long runs: always nohup + log, the laptop may disconnect
nohup bash -c ". ~/kolla-venv/bin/activate && kolla-ansible deploy -i ~/multinode > ~/kolla-deploy.log 2>&1; echo EXIT=\$? >> ~/kolla-deploy.log" &

# Prechecks need the test-images flag (deploy/reconfigure do not accept it)
kolla-ansible prechecks -i ~/multinode --use-test-images
```

Order for a fresh install: `install-deps` → `kolla-genpwd` → `bootstrap-servers` → `prechecks --use-test-images` → `deploy` → `post-deploy` → `init-cloud.sh`.

## Gotchas (each one cost time once)

1. `globals.yml` is passed as **extra-vars**, which beat inventory host vars. Never put `network_interface` in globals; it is set per host in `multinode` (server1 `enp0s31f6`, server2 `br-lan`, server3/4 `eno1`).
2. server2 runs Kolla against itself with `ansible_connection=local`. It needs `ansible_python_interpreter=/usr/bin/python3` (the venv has no `docker` module).
3. `--use-test-images` exists only on `prechecks`. `deploy` fails with "unrecognized arguments".
4. The one `fatal` "Timeout when waiting for search string MariaDB" during deploy is expected on first install (`...ignoring`).
5. Changing server2's network: write the new netplan, arm `systemd-run --on-active=180 /root/netplan-rollback.sh`, apply with a delayed `netplan apply`, verify SSH + gateway + another server + internet from the laptop, then `systemctl stop netplan-rollback.timer`. Never `netplan apply` blind over SSH.
6. cloud-init network config is disabled on server2 (`/etc/cloud/cloud.cfg.d/99-disable-network-config.cfg`) so it cannot overwrite the bridge.
7. Floating IPs add new MAC addresses on the building LAN. If the wall jack has port security / MAC limits, floating IPs will stop working: unconfirmed.

## Limits and capacity

- Each compute keeps ~3 GB for OS + Kolla agents: ~13 GB RAM for VMs per compute, ~39 GB total. **Do not overcommit RAM.**
- Disk: VMs use local ephemeral disk under Nova. server4 has no free LVM space (root uses the whole disk); server1 and server3 have ~363 GB free in `ubuntu-vg` (reserved for Cinder).
- All external traffic goes through server2's single 1 Gbps NIC.

## Open items

- [ ] Reserve `10.1.50.100-119` (and the Kolla API IP) with the network admin.
- [ ] Round 2: Cinder (LVM on server1 or server3), TLS on the APIs.
- [ ] Ubuntu 24.04 cloud image in Glance, then the Kubernetes VMs in project `infra` (1 control plane + 2 workers, `m1.k8s-worker`).
- [ ] Build own Kolla images into our registry.
- [ ] Confirm no MAC limit on the wall jack.
