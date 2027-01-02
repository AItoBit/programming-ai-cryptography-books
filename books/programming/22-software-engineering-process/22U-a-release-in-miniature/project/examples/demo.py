from importlib.metadata import version
from pathlib import Path
import sys

import rangeunit

assert version("rangeunit") == "0.2.0"
assert Path(rangeunit.__file__).resolve().is_relative_to(Path(sys.prefix).resolve())
assert rangeunit.clamp(-4, -2, 3) == -2
assert rangeunit.intersection((-2, 3), (3, 9)) == (3, 3)
assert rangeunit.intersection((-2, 2), (3, 9)) is None
print("Installed rangeunit 0.2.0 from the isolated environment")
print("Clamp:", rangeunit.clamp(-4, -2, 3))
print("Touching:", rangeunit.intersection((-2, 3), (3, 9)))
print("Disjoint:", rangeunit.intersection((-2, 2), (3, 9)))
