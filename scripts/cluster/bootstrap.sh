#!/usr/bin/env bash
set -euo pipefail

required=(git tmux python3)
missing=()
for cmd in "${required[@]}"; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    missing+=("$cmd")
  fi
done

if [[ ${#missing[@]} -gt 0 ]]; then
  echo "Missing commands: ${missing[*]}" >&2
  exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
STATE_DIR="${QZ_CLUSTER_STATE_DIR:-$HOME/.qz-cluster}"
mkdir -p "$STATE_DIR" "$STATE_DIR/logs" "$STATE_DIR/router"

if [[ ! -f "$STATE_DIR/qinchuan.env" ]]; then
  cp "$ROOT_DIR/deploy/cluster/templates/qinchuan/.env.template" "$STATE_DIR/qinchuan.env"
fi
if [[ ! -f "$STATE_DIR/zhixia.env" ]]; then
  cp "$ROOT_DIR/deploy/cluster/templates/zhixia/.env.template" "$STATE_DIR/zhixia.env"
fi

echo "Bootstrap complete"
echo "State dir: $STATE_DIR"
