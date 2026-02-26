#!/usr/bin/env bash
set -euo pipefail

SESSION_NAME="${QZ_TMUX_SESSION:-qz-cluster}"
STATE_DIR="${QZ_CLUSTER_STATE_DIR:-$HOME/.qz-cluster}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BASE_DIR="${QZ_WORKTREE_BASE:-$HOME/q-z-progect-worktrees}"
QINCHUAN_DIR="$BASE_DIR/qinchuan"
ZHIXIA_DIR="$BASE_DIR/zhixia"

mkdir -p "$STATE_DIR/logs" "$STATE_DIR/router"

if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
  echo "tmux session already exists: $SESSION_NAME"
  exit 0
fi

OPENCLAW_BIN="${QZ_OPENCLAW_BIN:-openclaw}"
QINCHUAN_LOG="$STATE_DIR/logs/qinchuan.log"
ZHIXIA_LOG="$STATE_DIR/logs/zhixia.log"
ROUTER_LOG="$STATE_DIR/logs/router.log"
QINCHUAN_PORT="${QZ_QINCHUAN_PORT:-18789}"
ZHIXIA_PORT="${QZ_ZHIXIA_PORT:-18790}"

QINCHUAN_CMD="cd '$QINCHUAN_DIR' && set -a && source '$STATE_DIR/qinchuan.env' && set +a && '$OPENCLAW_BIN' --profile qinchuan gateway run --allow-unconfigured --port '$QINCHUAN_PORT' --force >>'$QINCHUAN_LOG' 2>&1"
ZHIXIA_CMD="cd '$ZHIXIA_DIR' && set -a && source '$STATE_DIR/zhixia.env' && set +a && '$OPENCLAW_BIN' --profile zhixia gateway run --allow-unconfigured --port '$ZHIXIA_PORT' --force >>'$ZHIXIA_LOG' 2>&1"
ROUTER_CMD="cd '$ROOT_DIR' && python3 cluster/router.py --serve --db '$STATE_DIR/router/claims.db' >>'$ROUTER_LOG' 2>&1"

tmux new-session -d -s "$SESSION_NAME" -n qinchuan "bash -lc \"$QINCHUAN_CMD\""
tmux new-window -t "$SESSION_NAME" -n zhixia "bash -lc \"$ZHIXIA_CMD\""
tmux new-window -t "$SESSION_NAME" -n router "bash -lc \"$ROUTER_CMD\""
tmux new-window -t "$SESSION_NAME" -n logs "bash -lc 'tail -n 200 -F "$QINCHUAN_LOG" "$ZHIXIA_LOG" "$ROUTER_LOG"'"

echo "Started tmux session: $SESSION_NAME"
echo "Attach with: tmux attach -t $SESSION_NAME"
