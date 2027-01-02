"""Check MPFR against integer ties and evaluate two translation relations."""
import csv
from pathlib import Path
import sys

NAMES = ("clean", "truncate", "odd", "spike")


def exact_grid_answer(k):
    q, remainder = divmod(k, 16)
    return q + int(remainder > 8 or remainder == 8 and q % 2 != 0)


def load(path):
    with path.open(newline="") as source:
        return {int(r["k"]): {name: int(value) for name, value in r.items() if name != "k"}
                for r in csv.DictReader(source)}


def score(rows, report):
    assert sorted(rows) == list(range(96))
    for k, r in rows.items():
        expected = exact_grid_answer(k)
        assert r["mpfr256"] == r["mpfr512"] == r["clean"] == expected, (k, r)
    labels = {(True, True): "TP", (False, True): "FP",
              (True, False): "FN", (False, False): "TN"}
    tallies = {}
    with report.open("w", newline="") as result:
        writer = csv.writer(result)
        writer.writerow(["variant", "base", "endpoint", "comparison", "wrong", "alarm", "label"])
        for name in NAMES:
            for method, shift in (("exact", 32), ("two-ulp", 32), ("one-ulp", 16)):
                counts = dict.fromkeys(("TP", "FP", "FN", "TN"), 0)
                for k in range(64):
                    end = k + shift
                    wrong = any(rows[n][name] != exact_grid_answer(n) for n in (k, end))
                    if method == "exact":
                        alarm = any(rows[n][name] != rows[n]["mpfr512"] for n in (k, end))
                    else:
                        alarm = rows[end][name] != rows[k][name] + shift // 16
                    label = labels[(wrong, alarm)]
                    counts[label] += 1
                    writer.writerow((name, k, end, method, int(wrong), int(alarm), label))
                tallies[name, method] = counts
                print(name, method, " ".join(f"{k}={v}" for k, v in counts.items()))
    return tallies


def verify_exercises(rows, counts):
    assert [rows[k]["clean"] for k in (7, 8, 9, 24)] == [0, 0, 1, 2]
    assert rows[24]["clean"] != rows[8]["clean"] + 1
    assert rows[40]["clean"] == rows[8]["clean"] + 2
    assert rows[9]["truncate"] != rows[9]["clean"]
    assert rows[41]["truncate"] == rows[9]["truncate"] + 2
    assert counts["clean", "two-ulp"] == {"TP": 0, "FP": 0, "FN": 0, "TN": 64}
    assert counts["clean", "one-ulp"]["FP"] == 4
    assert counts["truncate", "two-ulp"]["FN"] == 30
    assert counts["odd", "two-ulp"]["FN"] == 4
    assert counts["spike", "two-ulp"]["TP"] == 1
    assert all(counts[name, "exact"]["FN"] == counts[name, "exact"]["FP"] == 0 for name in NAMES)
    print("96 MPFR results at each precision match the exact integer oracle")
    print("Every exercise witness and expected confusion count verified")


if __name__ == "__main__":
    values = load(Path(sys.argv[1]))
    verify_exercises(values, score(values, Path(sys.argv[2])))
