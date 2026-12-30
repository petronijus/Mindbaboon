#!/usr/bin/env bash
# Deploy the maintainer's instance: build and push the image, put the env on the Proxmox host,
# and have Ústředna roll the image out to the OCI container `mindbaboon` there (an LXC made
# from the image, declared in Ústředna's config/devices.yaml): a new container beside the
# running one, /app/data copied over, the old one kept stopped as the rollback. Only one
# instance ever runs: the scheduler has no lock over SQLite.
#
#   scripts/deploy.sh
#
# Where that instance runs is in the private overlay (scripts/overlay.sh).
#
# Self-hosting with Docker instead: docker-compose.yml (README, "Run").
set -euo pipefail
cd "$(dirname "$0")/.."

. scripts/overlay.sh
need MINDBABOON_URL
need MINDBABOON_PROXMOX
USTREDNA="${USTREDNA_REPO:-$HOME/Documents/Dev/ustredna}"
[[ -x "$USTREDNA/scripts/oci-deploy.sh" ]] || {
  echo "deploy: no ustredna checkout at $USTREDNA (set USTREDNA_REPO): it rolls the image out" >&2
  exit 1
}
[ -z "$(git status --porcelain)" ] || echo "deploy: ⚠ uncommitted changes go into this image" >&2

echo "→ build + push"
scripts/build-push.sh
echo "→ secrets: $(scripts/secrets-push.sh)"
echo "→ roll out"
"$USTREDNA/scripts/oci-deploy.sh" mindbaboon

body="$(curl -fsS -m 5 "$MINDBABOON_URL/api/health")"
running="$(printf '%s' "$body" | python3 -c 'import json, sys; print(json.load(sys.stdin)["version"])')"
[ "$running" = "$(cat VERSION)" ] || { echo "deploy: runs $running, but VERSION is $(cat VERSION)" >&2; exit 1; }
echo "deployed: $running"
