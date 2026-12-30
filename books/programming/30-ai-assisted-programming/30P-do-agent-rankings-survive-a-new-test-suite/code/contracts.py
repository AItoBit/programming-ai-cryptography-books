"""Fixed benchmark specifications for benign integer transformations."""
from dataclasses import dataclass


@dataclass(frozen=True)
class Task:
    number: int
    scale: int
    low: int
    high: int

    @property
    def limits(self):
        return self.low // self.scale, self.high // self.scale


def tasks():
    for case in range(24):
        scale = case % 3 + 1
        yield Task(case, scale, -scale * (2 + case % 5),
                   scale * (3 + (3 * case) % 7))
