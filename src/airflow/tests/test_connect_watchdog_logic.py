"""Test máy trạng thái connect_watchdog: python3 -m unittest discover -s src/airflow/tests (không cần Airflow)."""
import sys
import unittest
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "dags"))
import connect_watchdog_logic as w  # noqa: E402

NOW = datetime(2026, 12, 2, tzinfo=timezone.utc)


def st(connector="RUNNING", *tasks):
    return {"c1": {"connector": {"state": connector}, "tasks": [{"id": i, "state": s, **({"trace": "boom\nat x"} if s == "FAILED" else {})}
                                                                for i, s in enumerate(tasks)]}}


class Watchdog(unittest.TestCase):
    def run_step(self, statuses, state, mx=3):
        calls = []
        new, ev = w.step(statuses, state, lambda n, t: calls.append((n, t)), NOW, mx)
        return new, ev, calls

    def test_running_and_paused_untouched(self):
        new, ev, calls = self.run_step(st("PAUSED", "RUNNING"), {})
        self.assertEqual((ev, calls, new["firing"]), ([], [], {}))

    def test_failed_restart_then_resolved(self):
        s1, ev, calls = self.run_step(st("RUNNING", "FAILED"), {})
        self.assertEqual(calls, [("c1", 0)])
        self.assertEqual([e["status"] for e in ev], ["FIRING"])
        self.assertEqual((ev[0]["station"], ev[0]["severity"], ev[0]["rule"]), ("c1/task-0", "critical", "connect-task-failed"))
        self.assertIn("boom", ev[0]["description"])
        s2, ev, calls = self.run_step(st("RUNNING", "RUNNING"), s1)
        self.assertEqual([e["status"] for e in ev], ["RESOLVED"])
        self.assertEqual((s2, calls), ({"restarts": {}, "firing": {}}, []))

    def test_stops_after_max_but_keeps_alert_without_repeat(self):
        state, total, fired = {}, 0, 0
        for _ in range(6):
            state, ev, calls = self.run_step(st("RUNNING", "FAILED"), state)
            total += len(calls)
            fired += sum(e["status"] == "FIRING" for e in ev)
        self.assertEqual((total, fired), (3, 1))
        self.assertIn("DỪNG", state["firing"]["c1/task-0"]["desc"])

    def test_connector_failed_uses_connector_restart(self):
        _, ev, calls = self.run_step(st("FAILED", "RUNNING"), {})
        self.assertEqual((calls, ev[0]["station"]), ([("c1", None)], "c1/connector"))

    def test_restart_error_counts_attempt(self):
        def bad(n, t):
            raise OSError("down")
        new, ev = w.step(st("RUNNING", "FAILED"), {}, bad, NOW, 3)
        self.assertEqual(new["restarts"]["c1/task-0"], 1)
        self.assertIn("restart lỗi", ev[0]["description"])


if __name__ == "__main__":
    unittest.main()
