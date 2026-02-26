#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
STATE_DIR="${QZ_CLUSTER_STATE_DIR:-$HOME/.qz-cluster}"
INSTALL_CMD="${OPENCLAW_INSTALL_CMD:-curl -fsSL https://openclaw.im/install.sh | bash}"

mkdir -p "$STATE_DIR"

echo "[1/4] Installing OpenClaw if missing"
if ! command -v openclaw >/dev/null 2>&1; then
  # The official installer may end with an interactive setup step that
  # exits non-zero in non-TTY environments; continue if binary is installed.
  if ! bash -lc "$INSTALL_CMD"; then
    if ! command -v openclaw >/dev/null 2>&1; then
      echo "OpenClaw install failed" >&2
      exit 1
    fi
  fi
else
  echo "openclaw already installed"
fi

echo "[2/4] Bootstrapping cluster state"
"$ROOT_DIR/scripts/cluster/bootstrap.sh"

echo "[3/4] Preparing worktrees and SOUL profiles"
"$ROOT_DIR/scripts/cluster/setup-worktree.sh"

echo "[4/4] Starting tmux cluster"
"$ROOT_DIR/scripts/cluster/start-tmux.sh"

echo "Done. Run health check: $ROOT_DIR/scripts/cluster/healthcheck.sh"
