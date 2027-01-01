"""Build deterministic byte-backed examples from syntax trees."""
import json
import random
from pathlib import Path

B = ("bump", 2)
S = ("set", 1)
K = ("skip",)
seq = ("seq", S, B)
cases = [
    ("core-smoke", True, seq, 9),
    ("core-extended", False, seq, 9),
    ("nested-repeat", False, ("repeat", 2, ("repeat", 2, B)), 0),
    ("zero-count", False, ("repeat", 0, S), 7),
    ("zero-true", False, ("zero", B, S), 0),
    ("zero-false", False, ("zero", B, S), 3),
    ("already-terminal", True, K, 20),
]
rng = random.Random(3113)

def make(depth):
    if depth == 0 or rng.randrange(5) < 2:
        return rng.choice([K, ("bump", rng.randrange(4)), ("set", rng.randrange(4))])
    choice = rng.choice(["seq", "zero", "repeat"])
    if choice == "repeat":
        return (choice, rng.randrange(3), make(depth - 1))
    return (choice, make(depth - 1), make(depth - 1))

def render(shape):
    source = ""
    spans = []

    def emit(tree):
        nonlocal source
        tag = tree[0]
        idx = len(spans)
        spans.append([len(source), len(source) + len(tag)])
        source += tag
        args = []
        if tree[1:]:
            source += "("
            for i, x in enumerate(tree[1:]):
                if i:
                    source += ",\n"
                if isinstance(x, int):
                    source += str(x)
                    args.append(x)
                else:
                    args.append(emit(x))
            source += ")"
        return [tag, idx, *args]

    ast = emit(shape)
    return dict(ast=ast, source=source, spans=spans)

for i in range(80):
    cases.append((f"seed-{i}", False, make(3), rng.randrange(5)))
print(json.dumps([dict(name=name, core=core, initial=initial, **render(tree))
                  for name, core, tree, initial in cases], indent=2))

