#!/bin/bash
# Give GitLab users a random temporary password that MUST be changed at first login.
# Passwords are written only to secrets/gitlab-temp-passwords.txt (mode 600, git-ignored) and never printed.
# Usage: tools/gitlab-temp-passwords.sh user1 user2 ...
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=secrets/gitlab-temp-passwords.txt
mkdir -p secrets && chmod 700 secrets
umask 077
[ $# -gt 0 ] || { echo "usage: $0 <username>..."; exit 1; }

RUBY=$(mktemp); trap 'rm -f "$RUBY"' EXIT
{
  echo 'pw = {}'
  for u in "$@"; do
    [[ "$u" =~ ^[a-z0-9._-]+$ ]] || { echo "bad username: $u" >&2; exit 1; }
    p="$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | head -c 16)Aa1!"
    printf "pw['%s'] = '%s'\n" "$u" "$p"
    printf '%s\t%s\n' "$u" "$p" >> "$OUT.new"
  done
  cat <<'EOF'
pw.each do |username, password|
  user = User.find_by_username(username)
  if user.nil? then puts "#{username}: NOT FOUND"; next end
  user.password = password
  user.password_confirmation = password
  user.password_automatically_set = false
  user.password_expires_at = Time.current   # forces a new password at first login
  if user.save then puts "#{username}: temporary password set, must change at first login"
  else puts "#{username}: FAILED #{user.errors.full_messages.join(', ')}" end
end
EOF
} > "$RUBY"

ssh -o BatchMode=yes gitlab@10.1.50.16 'sudo docker exec -i gitlab gitlab-rails runner -' < "$RUBY" 2>&1 | grep -E ': (temporary|NOT FOUND|FAILED)'
mv "$OUT.new" "$OUT"
echo "saved to $OUT (only on this laptop)"
