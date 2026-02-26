import tempfile
import unittest
from pathlib import Path

from cluster.router import ClaimStore, RouteInput, route_message


class RouterTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.store = ClaimStore(Path(self.tmp.name) / "claims.db")

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def test_explicit_qinchuan_mention(self) -> None:
        decision = route_message(
            RouteInput(chat_id="c1", message_id="m1", text="@秦川 帮我润色这段文案"),
            self.store,
        )
        self.assertEqual(decision.target_node, "qinchuan")
        self.assertEqual(decision.partner_node, "zhixia")
        self.assertTrue(decision.dedupe_won)

    def test_explicit_zhixia_mention(self) -> None:
        decision = route_message(
            RouteInput(chat_id="c1", message_id="m2", text="@知夏 给出执行计划和数据校验"),
            self.store,
        )
        self.assertEqual(decision.target_node, "zhixia")
        self.assertEqual(decision.partner_node, "qinchuan")

    def test_dual_ingress_dedup(self) -> None:
        first = route_message(
            RouteInput(chat_id="c1", message_id="m3", text="今天进度如何"),
            self.store,
        )
        second = route_message(
            RouteInput(chat_id="c1", message_id="m3", text="今天进度如何"),
            self.store,
        )
        self.assertTrue(first.dedupe_won)
        self.assertFalse(second.dedupe_won)
        self.assertEqual(first.dedupe_owner, second.dedupe_owner)


if __name__ == "__main__":
    unittest.main()
