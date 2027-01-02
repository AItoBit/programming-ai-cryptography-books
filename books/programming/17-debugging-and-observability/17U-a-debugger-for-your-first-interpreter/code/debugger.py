"""A bounded interpreter for a recursive sum and a debugger for its frames."""
from dataclasses import asdict, dataclass
import argparse
import json


@dataclass
class Frame:
    n: int
    pc: int = 0
    value: int = 0


PROGRAM = ("base", "call", "add", "return")


class Machine:
    def __init__(self, n, skip=False):
        if type(n) is not int or not 0 <= n <= 1000:
            raise ValueError("argument must be an integer from 0 to 1000")
        self.stack = [Frame(n)]
        self.result = None
        self.skip = skip
        self.trace = []

    def inspect(self):
        return [asdict(frame) for frame in self.stack]

    def step(self):
        if not self.stack:
            raise StopIteration("program has returned")
        frame = self.stack[-1]
        op = PROGRAM[frame.pc]
        entry = {"before": self.inspect(), "op": op}
        if op == "base":
            frame.pc = 3 if frame.n == 0 else 1
        elif op == "call":
            frame.pc = 2
            self.stack.append(Frame(frame.n - 1))
        elif op == "add":
            frame.value += frame.n
            frame.pc = 3
        else:
            self.stack.pop()
            if self.skip and frame.n == 1 and self.stack:
                self.stack.pop()
                entry["fault"] = "discarded caller"
            if self.stack:
                self.stack[-1].value = frame.value
            else:
                self.result = frame.value
        self.trace.append(dict(entry, after=self.inspect(), result=self.result))
        return self.trace[-1]

    def run(self, breakpoints=()):
        """Continue to a breakpoint or halt; use step to leave a stopped location."""
        stops = set(breakpoints)
        while self.stack:
            top = self.stack[-1]
            if (top.n, PROGRAM[top.pc]) in stops:
                return "breakpoint"
            self.step()
        return "halted"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("n", type=int)
    parser.add_argument("--skip-caller", action="store_true")
    args = parser.parse_args()
    m = Machine(args.n, args.skip_caller)
    m.run()
    for event in m.trace:
        print(json.dumps(event))
    print(json.dumps({"returned": m.result}))


if __name__ == "__main__":
    main()
