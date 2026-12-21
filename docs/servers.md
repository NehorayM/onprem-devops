# Servers

Update this file whenever a fact about a machine changes. Raw output lives in `docs/hardware/`.

## Summary

| | server1 | server2 | server3 | server4 | server5 |
|---|---|---|---|---|---|
| IP | `10.1.50.10` | `10.1.50.11` | `10.1.50.12` | `10.1.50.13` | `10.1.50.14` |
| Login user | `server1` | `server2` | `server3` | `server4` | `root` (ESXi Host Client) |
| Model | Dell OptiPlex 7050 | HP EliteDesk 800 G4 SFF | HP EliteDesk 800 G1 SFF | HP EliteDesk 800 G2 SFF | HP EliteDesk 800 G2 SFF |
| CPU | i5-6500, 4C/4T | i5-8500, 6C/6T | i5-4570, 4C/4T | i5-6500, 4C/4T | i5-6500, 4C/4T |
| RAM | ~16GB | ~16GB | ~16GB | ~16GB | 15.9GB |
| Disk | Toshiba 466G HDD | WDC SN520 238G NVMe | Seagate 466G HDD | Toshiba DT01ACA0 466G HDD | Toshiba DT01ACA0 466G HDD |
| NIC | `enp0s31f6` I219-LM | `eno1` I219-LM | `eno1` I217-LM | `eno1` I219-LM | I219-LM (`vmnic0`), detected by ESXi 8 |
| MAC | `d8:9e:f3:13:84:97` | `c8:d9:d2:11:d3:85` | `8c:dc:d4:36:32:3b` | `a0:8c:fd:d2:69:81` | `a0:8c:fd:d8:40:39` |
| Boot key | F12 | F9 | F9 | F9 | F9 |
| OS | Ubuntu 24.04.5, kernel 6.8 | Ubuntu 24.04.5 | Ubuntu 24.04.5 | Ubuntu 24.04.5, kernel 6.8 | ESXi 8.0.3 (8.0U3e, build 24677879) |
| Root FS / free in `ubuntu-vg` | 98G / ~363G | 98G / ~135G | 98G / ~362G | 455G / 0 (installer used the whole disk) | - |
| Planned role | OpenStack compute | OpenStack controller + network | OpenStack compute | OpenStack compute | VMware ESXi 8 (no vCenter): Ubuntu VM with Vault, Prometheus, Grafana; other tooling if RAM allows |
| State | ready | OpenStack controller + network (Kolla), IP on bridge `br-lan` | ready | ready, UEFI | ESXi installed, UI at `https://10.1.50.14/ui` |

## Notes

- SSH key login and passwordless sudo (`/etc/sudoers.d/90-serverN`) work on server1-4. `ansible k8s -b -m command -a 'id -un'` returns `root` on all three.
- Free LVM space is left unallocated on purpose until the OpenStack storage layout (Cinder) is decided.
- Interface names differ between servers. Ansible must not hardcode them.
- etcd and OpenStack DBs are sensitive to disk latency. Only server2 has an SSD.
- Updates pending on server1-3 (45 on server1). Not applied yet, by decision. Ask before running.
- server2 has one NIC: solved with Linux bridge `br-lan` + veth pair (`veth-ext` for Neutron), see decision 0004.
- server4 was installed with `10.1.50.12` by mistake (same as server3), which caused packet loss on server3. Fixed on 2026-12-21 to `10.1.50.13`. Backup of the old netplan file in `/root/50-cloud-init.yaml.bak`.
- server4 root LV already uses the whole disk, unlike server1-3. Shrinking ext4 needs downtime, so storage planning for it is different. server4 has no second disk (checked 2026-12-21; the earlier `sdb` was the WD USB install drive).
- server5 came from another group, who approved a reset. Its old VMs were never checked (no login). Wiped on 2026-12-21: fresh ESXi 8 install with "overwrite VMFS datastore" (not upgrade, which would have kept the unknown root password).
- server5 installer warnings: CPU (i5-6500) may not be supported after ESXi 8, TPM 1.2 not used by ESXi 8. Both harmless for us.
- server5 HTTPS certificate is the self-signed default (CN `localhost.localdomain`), SHA256 `78:D8:6D:33:62:73:FE:A6:6D:3A:0F:3D:C8:F5:B1:1A:FF:43:DA:9A:C6:90:9A:B7:28:8D:F8:E1:8F:0E:6B:52`. Browsers warn; check this fingerprint before accepting.

## Adding a new server (checklist)

1. Install Ubuntu Server 24.04.5 from the SanDisk USB (the WD now holds the ESXi installer).
2. Static IP in the installer: subnet `10.1.0.0/16`, gateway and DNS `10.1.0.254`, no search domain, no proxy.
3. From the control machine: `ssh-copy-id`, then passwordless sudo in `/etc/sudoers.d/90-<user>`.
4. Run `docs/hardware/collect.sh`, save output as `docs/hardware/<server>.txt`.
5. Add it to `ansible/inventory.ini` and to the table above.
6. Log it in `docs/log/`.

## VMs on server5 (ESXi)

| VM | vCPU | RAM | Disk | IP | State |
|---|---|---|---|---|---|
| gitlab | 2 | 8 GB | 80 GB thin | `10.1.50.16` | Ubuntu 24.04.5 (autoinstall), user `gitlab` key-only, GitLab EE 19.6.4 in Docker Compose |
