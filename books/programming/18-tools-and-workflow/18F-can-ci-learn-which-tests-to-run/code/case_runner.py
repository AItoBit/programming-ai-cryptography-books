import sys
from pathlib import Path

sys.path.insert(0, str(Path(sys.argv[1]).resolve()))
from arithmetic import twice
from labels import label

name = sys.argv[2]
if name == "numeric":
    ok = all(twice(x) == 2*x for x in range(-12000, 12000))
elif name == "labels":
    ok = all(label(" " + str(i) + "a ") == str(i) + "a" for i in range(18000))
elif name == "smoke":
    ok = callable(twice) and callable(label)
else:
    raise ValueError(name)
print("pass" if ok else "fail")
