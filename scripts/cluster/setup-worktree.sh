#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BASE_DIR="${QZ_WORKTREE_BASE:-$HOME/q-z-progect-worktrees}"
QINCHUAN_DIR="$BASE_DIR/qinchuan"
ZHIXIA_DIR="$BASE_DIR/zhixia"

mkdir -p "$BASE_DIR"

# Create isolated runtime branches for each node if needed.
if ! git -C "$ROOT_DIR" show-ref --quiet refs/heads/runtime/qinchuan; then
  git -C "$ROOT_DIR" branch runtime/qinchuan
fi
if ! git -C "$ROOT_DIR" show-ref --quiet refs/heads/runtime/zhixia; then
  git -C "$ROOT_DIR" branch runtime/zhixia
fi

if [[ ! -d "$QINCHUAN_DIR/.git" ]]; then
  git -C "$ROOT_DIR" worktree add "$QINCHUAN_DIR" runtime/qinchuan
fi
if [[ ! -d "$ZHIXIA_DIR/.git" ]]; then
  git -C "$ROOT_DIR" worktree add "$ZHIXIA_DIR" runtime/zhixia
fi

mkdir -p "$QINCHUAN_DIR/agents" "$ZHIXIA_DIR/agents"
cp "$ROOT_DIR/deploy/cluster/templates/qinchuan/SOUL.md" "$QINCHUAN_DIR/agents/SOUL.md"
cp "$ROOT_DIR/deploy/cluster/templates/zhixia/SOUL.md" "$ZHIXIA_DIR/agents/SOUL.md"

echo "Worktrees ready"
echo "- QinChuan: $QINCHUAN_DIR"
echo "- ZhiXia:   $ZHIXIA_DIR"
