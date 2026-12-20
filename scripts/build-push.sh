#!/usr/bin/env bash
# Build the Mindbaboon image LOCALLY and push it to GHCR. Deploy then pulls it — the build
# does not run on the server or in GitHub CI. Always linux/amd64: a Mac builds arm64 otherwise.
#
# Prereqs (on your build machine):
#   - Docker running
#   - logged in to GHCR:  echo "$GHCR_PAT" | docker login ghcr.io -u petronijus --password-stdin
#       (PAT needs write:packages)
#
# Usage:
#   scripts/build-push.sh              # tag = VERSION file + :latest
#   MINDBABOON_TAG=0.11.3 scripts/build-push.sh
set -euo pipefail
cd "$(dirname "$0")/.."

REG="ghcr.io/petronijus/mindbaboon"
TAG="${MINDBABOON_TAG:-$(cat VERSION)}"

echo "→ building ${REG}:${TAG} (+ latest)"
docker buildx build --platform "${PLATFORM:-linux/amd64}" -t "${REG}:${TAG}" -t "${REG}:latest" --push .
echo "✓ pushed ${REG}:{${TAG},latest}"
echo "  Deploy:  scripts/deploy.sh (or docker compose -p mindbaboon pull && docker compose -p mindbaboon up -d)"
