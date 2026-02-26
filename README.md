# q-z-progect

QinChuan + ZhiXia dual-agent cluster scaffold for SSH Linux deployment.

## Goal
- QinChuan: cultural depth and taste gatekeeper.
- ZhiXia: data/planning/decomposition execution node.
- Both receive tasks using different Feishu self-built apps.
- Mention-based routing (`@秦川` / `@知夏`) with de-dup lock to prevent double replies.
- Default model: MiniMax 2.5 international (`MiniMax-M2.5`).

## Quick Start (local-first, no GitHub push required)

```bash
cd /root/q-z-progect
bash scripts/cluster/deploy-openclaw.sh
bash scripts/cluster/healthcheck.sh
```

If you need a local backup snapshot before any push:

```bash
bash scripts/cluster/snapshot-local.sh
```

## Directory Layout

- `cluster/router.py`: mention routing + sqlite dedupe lock + HTTP endpoint (`/route`).
- `deploy/cluster/templates/qinchuan/SOUL.md`: QinChuan thinking profile.
- `deploy/cluster/templates/zhixia/SOUL.md`: ZhiXia thinking profile.
- `deploy/cluster/templates/*/.env.template`: dual Feishu app and MiniMax placeholders.
- `scripts/cluster/bootstrap.sh`: state/env bootstrap.
- `scripts/cluster/setup-worktree.sh`: create qinchuan/zhixia worktrees.
- `scripts/cluster/start-tmux.sh`: start two nodes + router in tmux.
- `scripts/cluster/healthcheck.sh`: smoke checks for routing and runtime.
- `scripts/cluster/stop.sh`: stop tmux cluster session.

## Feishu Dual-App Notes

Fill these files after bootstrap:

- `~/.qz-cluster/qinchuan.env`
- `~/.qz-cluster/zhixia.env`

Set each node to different Feishu app credentials:

- `FEISHU_APP_ID`
- `FEISHU_APP_SECRET`

Both nodes can receive messages. The router decides owner based on mention and lock.

## Router CLI Examples

```bash
python3 cluster/router.py --chat-id c1 --message-id m1 --text "@秦川 帮我润色"
python3 cluster/router.py --chat-id c1 --message-id m2 --text "@知夏 给出计划"
python3 cluster/router.py --serve --bind 127.0.0.1 --port 18795
```

## Tests

```bash
python3 -m unittest tests/test_router.py
```
