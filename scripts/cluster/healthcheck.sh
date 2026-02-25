#!/usr/bin/env bash
set -euo pipefail

SESSION_NAME="${QZ_TMUX_SESSION:-qz-cluster}"
STATE_DIR="${QZ_CLUSTER_STATE_DIR:-$HOME/.qz-cluster}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
QINCHUAN_PORT="${QZ_QINCHUAN_PORT:-18789}"
ZHIXIA_PORT="${QZ_ZHIXIA_PORT:-18790}"

status=0

if tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
  echo "[ok] tmux session exists: $SESSION_NAME"
else
  echo "[err] tmux session missing: $SESSION_NAME"
  status=1
fi

if ss -ltn "( sport = :$QINCHUAN_PORT )" | rg -q ":$QINCHUAN_PORT"; then
  echo "[ok] qinchuan gateway listening on :$QINCHUAN_PORT"
else
  echo "[err] qinchuan gateway is not listening on :$QINCHUAN_PORT"
  status=1
fi

if ss -ltn "( sport = :$ZHIXIA_PORT )" | rg -q ":$ZHIXIA_PORT"; then
  echo "[ok] zhixia gateway listening on :$ZHIXIA_PORT"
else
  echo "[err] zhixia gateway is not listening on :$ZHIXIA_PORT"
  status=1
fi

for f in "$STATE_DIR/qinchuan.env" "$STATE_DIR/zhixia.env"; do
  if [[ -f "$f" ]]; then
    echo "[ok] env file present: $f"
  else
    echo "[err] missing env file: $f"
    status=1
  fi
done

if python3 "$ROOT_DIR/cluster/router.py" --db "$STATE_DIR/router/claims.db" --chat-id health --message-id 1 --text "@秦川 输出文案" >/tmp/qz-health-router.json; then
  target=$(python3 - <<'PY'
import json
with open('/tmp/qz-health-router.json','r',encoding='utf-8') as f:
    print(json.load(f)['target_node'])
PY
)
  echo "[ok] router smoke test target=$target"
else
  echo "[err] router smoke test failed"
  status=1
fi

if python3 "$ROOT_DIR/cluster/router.py" --db "$STATE_DIR/router/claims.db" --chat-id health --message-id 2 --text "@知夏 给我计划" >/tmp/qz-health-router2.json; then
  target=$(python3 - <<'PY'
import json
with open('/tmp/qz-health-router2.json','r',encoding='utf-8') as f:
    print(json.load(f)['target_node'])
PY
)
  echo "[ok] router mention test target=$target"
else
  echo "[err] router mention test failed"
  status=1
fi

exit "$status"
