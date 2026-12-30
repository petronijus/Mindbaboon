# shellcheck shell=bash
# Sourced by deploy.sh and secrets-push.sh, from the repo root. Finds the private overlay (the clone of
# Mindbaboon-private, in ./private or beside this clone in ../private) and reads from its
# config/deploy.env where the maintainer's instance runs, so that this public repo does not say it:
#
#   MINDBABOON_URL       the app's address, asked for its version after a deploy
#   MINDBABOON_PROXMOX   SSH target of the Proxmox host
#
# What the environment sets already wins.
OVERLAY=""
for d in private ../private; do
  if [ -d "$d/config" ]; then OVERLAY="$d"; break; fi
done
if [ -n "$OVERLAY" ] && [ -f "$OVERLAY/config/deploy.env" ]; then
  while IFS='=' read -r name value; do
    if [[ "$name" == MINDBABOON_* && -z "${!name:-}" ]]; then export "$name=$value"; fi
  done <"$OVERLAY/config/deploy.env"
fi

# need <variable>: ends the script when neither the environment nor the overlay sets it.
need() {
  [ -n "${!1:-}" ] || { echo "$(basename "$0" .sh): $1 is not set; it comes from config/deploy.env of the overlay (clone Mindbaboon-private into ./private) or the environment" >&2; exit 1; }
}
