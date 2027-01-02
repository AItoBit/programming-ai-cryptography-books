import json
from pathlib import Path
import unittest

from debugger import Machine


class DebuggerTests(unittest.TestCase):
    def test_breakpoint_and_step(self):
        m = Machine(3)
        stop = m.run({(2, "add")})
        self.assertEqual(stop, "breakpoint")
        self.assertEqual(m.inspect(), [
            {"n": 3, "pc": 2, "value": 0},
            {"n": 2, "pc": 2, "value": 1},
        ])
        self.assertEqual(m.step()["op"], "add")
        self.assertEqual(m.inspect()[-1]["value"], 3)
        self.assertEqual(m.run({(2, "add")}), "halted")
        self.assertEqual(m.result, 6)

    def test_normal_calls_and_returns(self):
        for n in range(41):
            m = Machine(n)
            m.run()
            self.assertEqual(m.result, n * (n + 1) // 2)
            self.assertEqual(len(m.trace), 4 * n + 2)
            for event in m.trace:
                delta = len(event["after"]) - len(event["before"])
                self.assertEqual(delta, {"call": 1, "return": -1}.get(event["op"], 0))

    def test_premature_return(self):
        m = Machine(3, skip=True)
        self.assertEqual(m.run({(2, "add")}), "halted")
        self.assertEqual(m.result, 4)
        fault, = [e for e in m.trace if "fault" in e]
        self.assertEqual([f["n"] for f in fault["before"]], [3, 2, 1])
        self.assertEqual([f["n"] for f in fault["after"]], [3])
        self.assertEqual(fault["after"][-1]["value"], 1)

    def test_invalid_and_halt(self):
        for n in (-1, 1001, True, "3"):
            with self.assertRaises(ValueError):
                Machine(n)
        m = Machine(0)
        m.run()
        with self.assertRaises(StopIteration):
            m.step()

    def test_checked_fixture(self):
        fixture = json.loads((Path(__file__).parents[1] / "data/sum3.json").read_text())
        for skip, key in [(False, "normal"), (True, "fault")]:
            m = Machine(fixture["n"], skip)
            m.run()
            self.assertEqual(m.result, fixture[key]["result"])
            self.assertEqual(len(m.trace), fixture[key]["steps"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
