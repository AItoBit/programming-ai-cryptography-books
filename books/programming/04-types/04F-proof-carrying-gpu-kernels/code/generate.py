"""Generate closed Lean proof obligations from data. No input text becomes code."""
import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def grid(n, tile):
    return (n + tile - 1) // tile


def cert(h, w, masked):
    return f"⟨{h},{w},{grid(h,8)},{grid(w,16)},{h*w},{h*w},{str(masked).lower()}⟩"


def load():
    with (ROOT / "data/shapes.csv").open() as stream:
        return [(s, int(h), int(w)) for s, h, w in list(csv.reader(stream))[1:]]


def generate():
    lines = ["import Bounds", "", "open Tile", "namespace Cases", ""]
    held = []
    seen = set()
    for i, (split, h, w) in enumerate(load()):
        if split not in ("development", "holdout") or (h, w) in seen:
            raise ValueError("unexpected split or duplicate shape")
        if not (1 <= h <= 8 * 65535 and 1 <= w <= 16 * 65535):
            raise ValueError("shape outside the study policy")
        seen.add((h, w))
        lines.append(f"-- {split} / {h} x {w}")
        for masked in (False, True):
            ok = masked or (h % 8 == 0 and w % 16 == 0)
            name = f"case{i}_{'masked' if masked else 'plain'}"
            lines.append(f"def {name} : Cert := {cert(h,w,masked)}")
            lines.append(f"theorem {name}_check : check {name} = {str(ok).lower()} := by decide")
            if ok:
                lines += [f"theorem {name}_safe (r s : Nat) (v : visits {name} r s) :",
                          f"    r * {name}.cols + s < {name}.src ∧ r * {name}.cols + s < {name}.dst :=",
                          f"  access_safe {name}_check v"]
            if split == "holdout" and masked:
                held.append(f"(case{i}_plain, case{i}_masked)")
        lines.append("")
    lines += ["def heldOut : List (Cert × Cert) := [", "  " + ",\n  ".join(held) + "]",
              "", "end Cases", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    (ROOT / "lean/Certificates.lean").write_text(generate(), encoding="utf-8")
