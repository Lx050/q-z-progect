#!/usr/bin/env python3
"""Cluster router for QinChuan/ZhiXia dual-agent ingress.

Features:
- Mention-based routing (@qinchuan/@zhixia and Chinese aliases)
- Deterministic default routing when no explicit mention
- De-duplication lock via sqlite so two app endpoints don't double reply
- Optional HTTP endpoint for channel adapters
"""

from __future__ import annotations

import argparse
import json
import re
import sqlite3
import time
from dataclasses import asdict, dataclass
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Optional

QINCHUAN_ALIASES = ("秦川", "qinchuan", "qc")
ZHIXIA_ALIASES = ("知夏", "zhixia", "zx")


@dataclass
class RouteInput:
    chat_id: str
    message_id: str
    text: str
    default_node: str = "qinchuan"


@dataclass
class RouteDecision:
    target_node: str
    partner_node: str
    reason: str
    dedupe_owner: str
    dedupe_won: bool


class ClaimStore:
    def __init__(self, db_path: Path) -> None:
        self.db_path = db_path
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        self._init_db()

    def _init_db(self) -> None:
        with sqlite3.connect(self.db_path) as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS message_claims (
                    message_key TEXT PRIMARY KEY,
                    owner_node TEXT NOT NULL,
                    claimed_at INTEGER NOT NULL
                )
                """
            )

    def claim(self, message_key: str, node: str) -> tuple[str, bool]:
        now = int(time.time())
        with sqlite3.connect(self.db_path) as conn:
            try:
                conn.execute(
                    "INSERT INTO message_claims(message_key, owner_node, claimed_at) VALUES (?, ?, ?)",
                    (message_key, node, now),
                )
                return node, True
            except sqlite3.IntegrityError:
                row = conn.execute(
                    "SELECT owner_node FROM message_claims WHERE message_key = ?", (message_key,)
                ).fetchone()
                owner = row[0] if row else node
                return owner, False


def _contains_alias(text: str, aliases: tuple[str, ...]) -> bool:
    lower = text.lower()
    for alias in aliases:
        if alias.isascii():
            if re.search(rf"(^|\s|@){re.escape(alias.lower())}(\b|\s|$)", lower):
                return True
        else:
            if f"@{alias}" in text or alias in text:
                return True
    return False


def route_target(text: str, default_node: str = "qinchuan") -> tuple[str, str]:
    has_q = _contains_alias(text, QINCHUAN_ALIASES)
    has_z = _contains_alias(text, ZHIXIA_ALIASES)

    if has_q and not has_z:
        return "qinchuan", "explicit_mention_qinchuan"
    if has_z and not has_q:
        return "zhixia", "explicit_mention_zhixia"
    if has_q and has_z:
        return default_node, "dual_mention_default"
    return default_node, "no_mention_default"


def partner_for(node: str) -> str:
    return "zhixia" if node == "qinchuan" else "qinchuan"


def route_message(msg: RouteInput, store: ClaimStore) -> RouteDecision:
    target, reason = route_target(msg.text, msg.default_node)
    message_key = f"{msg.chat_id}:{msg.message_id}"
    owner, won = store.claim(message_key, target)
    return RouteDecision(
        target_node=target,
        partner_node=partner_for(target),
        reason=reason,
        dedupe_owner=owner,
        dedupe_won=won,
    )


class RouterHandler(BaseHTTPRequestHandler):
    store: ClaimStore

    def _write_json(self, status: int, payload: dict) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self) -> None:  # noqa: N802
        if self.path != "/route":
            self._write_json(404, {"error": "not_found"})
            return

        try:
            length = int(self.headers.get("Content-Length", "0"))
            raw = self.rfile.read(length)
            payload = json.loads(raw.decode("utf-8"))
            msg = RouteInput(
                chat_id=str(payload["chat_id"]),
                message_id=str(payload["message_id"]),
                text=str(payload.get("text", "")),
                default_node=str(payload.get("default_node", "qinchuan")),
            )
            decision = route_message(msg, self.store)
            self._write_json(200, asdict(decision))
        except (KeyError, ValueError, TypeError, json.JSONDecodeError) as exc:
            self._write_json(400, {"error": "bad_request", "detail": str(exc)})

    def log_message(self, fmt: str, *args: object) -> None:
        return


def serve_http(store: ClaimStore, bind: str, port: int) -> None:
    RouterHandler.store = store
    server = ThreadingHTTPServer((bind, port), RouterHandler)
    print(f"router listening on http://{bind}:{port}/route")
    server.serve_forever()


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="QinChuan/ZhiXia cluster router")
    parser.add_argument("--db", default="/root/.qz-cluster/router/claims.db")
    parser.add_argument("--chat-id", help="chat id")
    parser.add_argument("--message-id", help="message id")
    parser.add_argument("--text", default="", help="message text")
    parser.add_argument("--default-node", default="qinchuan", choices=["qinchuan", "zhixia"])
    parser.add_argument("--serve", action="store_true", help="run HTTP server")
    parser.add_argument("--bind", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=18795)
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    store = ClaimStore(Path(args.db))

    if args.serve:
        serve_http(store, args.bind, args.port)
        return 0

    if not args.chat_id or not args.message_id:
        raise SystemExit("--chat-id and --message-id are required in CLI mode")

    msg = RouteInput(
        chat_id=args.chat_id,
        message_id=args.message_id,
        text=args.text,
        default_node=args.default_node,
    )
    decision = route_message(msg, store)
    print(json.dumps(asdict(decision), ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
