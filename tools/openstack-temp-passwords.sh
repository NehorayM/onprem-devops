#!/bin/bash
# Give OpenStack (Keystone) users a random temporary password.
# Passwords go to server2 over stdin (not on any command line) and are saved only to
# secrets/openstack-temp-passwords.txt on this laptop (mode 600, git-ignored). Never printed.
# Usage: tools/openstack-temp-passwords.sh user1 user2 ...
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=secrets/openstack-temp-passwords.txt
mkdir -p secrets && chmod 700 secrets
umask 077
[ $# -gt 0 ] || { echo "usage: $0 <username>..."; exit 1; }

DATA=$(mktemp); trap 'rm -f "$DATA" "$OUT.new"' EXIT
for u in "$@"; do
  [[ "$u" =~ ^[a-z0-9._-]+$ ]] || { echo "bad username: $u" >&2; exit 1; }
  p="$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | head -c 16)Aa1!"
  printf '%s\t%s\n' "$u" "$p" >> "$DATA"
done

ssh -o BatchMode=yes server2@10.1.50.11 '. ~/kolla-venv/bin/activate; OS_CLIENT_CONFIG_FILE=/etc/kolla/clouds.yaml python3 -c "
import sys, openstack
conn = openstack.connect(cloud=\"kolla-admin\")
for line in sys.stdin:
    user, pw = line.rstrip(\"\n\").split(\"\t\")
    u = conn.identity.find_user(user, domain_id=\"default\")
    if not u:
        print(user + \": NOT FOUND\"); continue
    conn.identity.update_user(u, password=pw)
    print(user + \": temporary password set\")
"' < "$DATA"
cp "$DATA" "$OUT.new" && mv "$OUT.new" "$OUT"
echo "saved to $OUT (only on this laptop)"
