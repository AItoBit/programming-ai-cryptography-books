import csv
from decimal import Decimal, ROUND_HALF_UP
import itertools
import json
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
EVIDENCE = ROOT / "evidence"


def independent(spec):
    hundred = Decimal(10000)
    gross = sum(q * p for q,p in spec["items"])
    discount = int((Decimal(gross) * spec["discount_bp"] / hundred).quantize(Decimal(1), rounding=ROUND_HALF_UP))
    tax = int((Decimal(gross - discount) * spec["tax_bp"] / hundred).quantize(Decimal(1), rounding=ROUND_HALF_UP))
    return {"accepted": True, "gross":gross, "discount":discount, "tax":tax,
            "total":gross - discount + tax}


def main():
    presets = json.loads((ROOT / "data/invoices.json").read_text())
    names, inputs, expect = [], [], []
    for row in presets:
        item = {k:v for k,v in row.items() if k not in {"case","valid"}}
        names.append(row["case"])
        inputs.append(json.dumps(item))
        expect.append(independent(item) if row["valid"] else {"accepted": False})
    for cents, rate, tax in itertools.product(range(6), (0,5000,10000), (0,750,5000,10000)):
        item = {"items":[[1,cents],[2,1]],"discount_bp":rate,"tax_bp":tax}
        names.append(f"generated-{cents}-{rate}-{tax}")
        inputs.append(json.dumps(item))
        expect.append(independent(item))
    names.append("malformed-json")
    inputs.append("{broken record")
    expect.append({"accepted": False})
    with (EVIDENCE / "transcript.csv").open("w",newline="") as fp:
        writer = csv.writer(fp)
        writer.writerow(["language","stage","case","observed"])
        for language, executable, script in [("Python","python3","invoice.py"),("PHP","php","invoice.php")]:
            for stage in ("legacy","subtotal","refactored"):
                p = subprocess.run([executable,str(ROOT/"code"/script),stage],input="\n".join(inputs)+"\n",
                                   text=True,capture_output=True,check=True,timeout=20)
                assert not p.stderr, p.stderr
                actual = list(map(json.loads,p.stdout.splitlines()))
                assert len(actual) == len(expect)
                for case, observed, wanted in zip(names,actual,expect,strict=True):
                    assert observed == wanted, (language,stage,case,observed,wanted)
                    writer.writerow([language,stage,case,json.dumps(observed,sort_keys=True)])
                print(language, stage, len(actual), "exact invoices including rejections")
    assert expect[names.index("round-once")]["discount"] == 1
    assert 2 * int(Decimal("0.5").quantize(Decimal(1),rounding=ROUND_HALF_UP)) == 2
    print(f"{len(names)*6} exact stage observations; per-line rounding mutation detected")


if __name__ == "__main__":
    main()
