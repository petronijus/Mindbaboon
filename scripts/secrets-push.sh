#!/usr/bin/env bash
# Decrypt the overlay's env and put it on the Proxmox host, where Ústředna reads it into the
# container at every deploy (`env_file` of the OCI container `mindbaboon`):
#
#   scripts/secrets-push.sh       # then scripts/deploy.sh, so the container takes it in
#
# The overlay is the clone of Mindbaboon-private, in ./private or beside this clone in
# ../private. Decrypted here, never on the host: the age key is shared by every dev repo.
set -euo pipefail
cd "$(dirname "$0")/.."

PVE="${MINDBABOON_PROXMOX:-root@proxmox.home.arpa}"
FILE=/etc/oci-config/mindbaboon/mindbaboon.env
KEY_ITEM="SOPS age key (dev repos)"

ENC=""
for d in private ../private; do
  [ -f "$d/config/env.sops" ] && { ENC="$d/config/env.sops"; break; }
done
[ -n "$ENC" ] || { echo "secrets-push: no overlay in ./private or ../private (clone Mindbaboon-private)" >&2; exit 1; }
command -v sops >/dev/null || { echo "secrets-push: sops is missing" >&2; exit 1; }

# --account is required: with two accounts, op "succeeds" with nothing.
key="$(op document get "$KEY_ITEM" --account "${OP_ACCOUNT:-my}" 2>/dev/null | grep '^AGE-SECRET-KEY')" \
  || { echo "secrets-push: cannot read '$KEY_ITEM' from 1Password (op signed in?)" >&2; exit 1; }

tmp="$(mktemp -d)"
chmod 700 "$tmp"
trap 'rm -rf "$tmp"' EXIT
SOPS_AGE_KEY="$key" sops -d --input-type binary --output-type binary "$ENC" >"$tmp/env"
# A broken decryption must never replace a working file with an empty one.
[ -s "$tmp/env" ] || { echo "secrets-push: the decrypted env is empty; not touching the host" >&2; exit 1; }

if [ "$(sha256sum <"$tmp/env")" = "$(ssh -o BatchMode=yes "$PVE" "[ ! -f $FILE ] || sha256sum <$FILE" || true)" ]; then
  echo "unchanged"
  exit 0
fi
# Beside, then swapped in; the version before stays as .prev.
ssh -o BatchMode=yes "$PVE" "install -d -m 755 ${FILE%/*} &&
  install -m 600 /dev/stdin $FILE.new &&
  { [ ! -f $FILE ] || cp -p $FILE $FILE.prev; } && mv $FILE.new $FILE" <"$tmp/env"
echo "changed"
