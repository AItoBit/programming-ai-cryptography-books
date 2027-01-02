import csv
import json
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
LANGS = ("py", "d", "nim", "cr")


def emit(lang, cases, mode):
    code = (ROOT / "code" / f"backend.{lang}").read_text()
    if lang == "d":
        prefix, line, tail = '\nimport std.stdio : writeln;\nvoid main() {\n', '  writeln({id}, "\\t", {call});\n', '}\n'
    else:
        prefix, tail = "\n", ""
        line = {"py": 'print({id} + "\\t" + {call})\n',
                "nim": 'echo {id} & "\\t" & {call}\n',
                "cr": 'puts {id} + "\\t" + {call}\n'}[lang]
    return code + prefix + "".join(line.format(id=json.dumps(v["id"]),
        call=f'ratio({v["a"]}, {v["b"]}, {mode})') for v in cases) + tail


def validate(guide):
    if guide.get("schema") != 1 or not guide.get("cases") or not guide.get("versions"):
        raise ValueError("incomplete guide schema")
    found = set()
    for row in guide["cases"]:
        name = row["id"]
        if not re.fullmatch(r"[a-z][a-z0-9-]*", name) or name in found:
            raise ValueError("invalid or duplicate identifier")
        found.add(name)
        if any(type(row[x]) != int or abs(row[x]) > 10000 for x in ("a", "b")):
            raise ValueError("invalid operand")
        if not re.fullmatch(r"(?:-?[0-9]+|undefined)", row["expected"]):
            raise ValueError("invalid expected result")
    found = set()
    for version in guide["versions"]:
        name = version["id"]
        if (not re.fullmatch(r"[0-9]+\.[0-9]+", name) or name in found
                or type(version["mode"]) != int or version["mode"] not in (0, 1, 2)):
            raise ValueError("invalid version")
        found.add(name)


def run(guide):
    validate(guide)
    expected = {c["id"]: c["expected"] for c in guide["cases"]}
    rows, verdicts = [], []
    evidence = ROOT / "evidence"
    generation = evidence / "generated"
    generation.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        for lang in LANGS:
            for version in guide["versions"]:
                name, mode = version["id"], version["mode"]
                module_name = "examples_" + name.replace(".", "_")
                example = generation / f"{module_name}.{lang}"
                example.write_text(emit(lang, guide["cases"], mode))
                out = str(Path(temp) / "lab")
                command = {"d": ["ldc2", str(example), "-of=" + out],
                           "nim": ["nim", "c", "--hints:off", "--out:" + out, "--nimcache:" + temp + "/cache", str(example)],
                           "cr": ["crystal", "build", str(example), "-o", out]}
                if lang == "py":
                    execute = ["python3", str(example)]
                else:
                    subprocess.run(command[lang], check=True, timeout=90)
                    execute = [out]
                response = subprocess.run(execute, check=True, capture_output=True, text=True, timeout=10)
                pairs = [line.split("\t") for line in response.stdout.splitlines()]
                assert len(pairs) == len(expected) and [p[0] for p in pairs] == list(expected)
                changes = [id for id, value in pairs if value != expected[id]]
                for id, actual in pairs:
                    rows.append([lang, name, id, expected[id], actual, actual != expected[id]])
                verdicts.append([lang, name, len(changes), ",".join(changes)])
                print(lang, name, len(changes), ",".join(changes))
    assert [x[2] for x in verdicts] == [0, 0, 3, 1] * len(LANGS)
    for name, header, data in [
        ("results", ["language", "version", "case", "expected", "actual", "changed"], rows),
        ("verdicts", ["language", "version", "changed_count", "case_ids"], verdicts),
    ]:
        with (evidence / f"{name}.csv").open("w", newline="") as stream:
            w = csv.writer(stream)
            w.writerow(header)
            w.writerows(data)
    print(f"{len(rows)} executable observations. In each language 2 of 3 lab upgrades flagged.")


if __name__ == "__main__":
    guide = json.loads((ROOT / "data/guide.json").read_text())
    validate(guide)
    for bad in ({**guide, "cases": guide["cases"] * 2}, {**guide, "schema": 2},
                {**guide, "versions": [{"id": "../out", "mode": 3}]}):
        try:
            validate(bad)
        except ValueError:
            pass
        else:
            raise AssertionError("accepted invalid guide")
    run(guide)
