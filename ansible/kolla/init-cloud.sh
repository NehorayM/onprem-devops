#!/bin/bash
# First objects in our OpenStack (run on server2 after `kolla-ansible post-deploy`). Idempotent.
# Uses /etc/kolla/clouds.yaml (admin credentials stay on server2, never printed).
set -euo pipefail
. ~/kolla-venv/bin/activate
export OS_CLIENT_CONFIG_FILE=/etc/kolla/clouds.yaml OS_CLOUD=kolla-admin
os() { openstack "$@"; }
exists() { os "$1" show "$2" >/dev/null 2>&1; }

# External network = the building LAN, through server2's veth-ext (Kolla's physnet1 -> br-ex)
exists network public || os network create --external --share \
  --provider-network-type flat --provider-physical-network physnet1 public
exists subnet public-subnet || os subnet create --network public --no-dhcp \
  --subnet-range 10.1.0.0/16 --gateway 10.1.0.254 \
  --allocation-pool start=10.1.50.100,end=10.1.50.119 --dns-nameserver 10.1.0.254 public-subnet

# Internal tenant network + router to the LAN
exists network internal || os network create internal
exists subnet internal-subnet || os subnet create --network internal \
  --subnet-range 192.168.100.0/24 --dns-nameserver 10.1.0.254 internal-subnet
if ! exists router router1; then
  os router create router1
  os router set --external-gateway public router1
  os router add subnet router1 internal-subnet
fi

# Test image + flavor
if ! exists image cirros; then
  curl -fsSL -o /tmp/cirros.img https://download.cirros-cloud.net/0.6.3/cirros-0.6.3-x86_64-disk.img
  os image create --disk-format qcow2 --container-format bare --public --file /tmp/cirros.img cirros
fi
exists flavor m1.tiny || os flavor create --ram 512 --disk 1 --vcpus 1 m1.tiny
exists flavor m1.small || os flavor create --ram 2048 --disk 20 --vcpus 1 m1.small
exists flavor m1.medium || os flavor create --ram 4096 --disk 40 --vcpus 2 m1.medium
exists flavor m1.k8s-worker || os flavor create --ram 6144 --disk 40 --vcpus 2 m1.k8s-worker

# Allow ping + SSH in the default security group of the admin project
PROJ=$(os project show admin -f value -c id)
SG=$(os security group list --project "$PROJ" -f value -c ID -c Name | awk '$2=="default"{print $1}')
os security group rule list "$SG" -f value -c "IP Protocol" -c "Port Range" | grep -q "^icmp" || \
  os security group rule create --proto icmp "$SG" >/dev/null
os security group rule list "$SG" -f value -c "IP Protocol" -c "Port Range" | grep -q "^tcp 22:22" || \
  os security group rule create --proto tcp --dst-port 22 "$SG" >/dev/null

# Keypair from server2's deploy key
exists keypair server2-key || os keypair create --public-key ~/.ssh/id_ed25519.pub server2-key >/dev/null

# Test VM with a floating IP
if ! exists server test-vm; then
  os server create --image cirros --flavor m1.tiny --network internal --key-name server2-key --wait test-vm >/dev/null
fi
FIP=$(os server show test-vm -f json -c addresses | python3 -c 'import sys,json,re; a=json.load(sys.stdin)["addresses"]; m=re.findall(r"10\.1\.50\.\d+", str(a)); print(m[0] if m else "")')
if [ -z "$FIP" ]; then
  FIP=$(os floating ip create public -f value -c floating_ip_address)
  os server add floating ip test-vm "$FIP"
fi
echo "test-vm floating IP: $FIP"
os server list -c Name -c Status -c Networks
