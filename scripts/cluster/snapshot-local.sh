#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SNAP_DIR="${QZ_SNAPSHOT_DIR:-$HOME/q-z-snapshots}"
TS="$(date +%Y%m%d-%H%M%S)"
mkdir -p "$SNAP_DIR"

cd "$ROOT_DIR"
SNAP_FILE="$SNAP_DIR/q-z-progect-$TS.tar.gz"

tar --exclude='.git' -czf "$SNAP_FILE" .

echo "Snapshot saved: $SNAP_FILE"
