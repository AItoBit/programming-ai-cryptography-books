import csv
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
cases = json.loads((ROOT / "data/scenario.json").read_text())


def ask(cmd, lines):
    p = subprocess.run(cmd, input="\n".join(lines) + "\n", text=True,
                       capture_output=True, timeout=15, check=True)
    assert not p.stderr, (cmd, p.stderr)
    return p.stdout.splitlines()


def main():
    tmp = Path(sys.argv[1])
    commands = {
        "java": ["java", "-cp", str(tmp / "java") + ":" + os.environ["JDBC_CLASSPATH"], "BookingLab"],
        "ts": ["node", "--no-warnings", tmp / "ts/booking.js"],
    }
    rows = []
    for lang, command in commands.items():
        for storage in ("memory", "sqlite"):
            database = tmp / f"{lang}-{storage}.db"
            cmd = [*command, storage, str(database)]
            observed = ask(cmd, [x[0] for x in cases])
            assert observed == [x[1] for x in cases], (lang, storage, observed)
            for (line, expected), got in zip(cases, observed, strict=True):
                rows.append([lang, storage, line, expected, got])
            follow_up = ask(cmd, ["L hall", "L loft"])
            want = ["LIST b,c", "LIST d"] if storage == "sqlite" else ["LIST -"] * 2
            assert follow_up == want
            rows.extend([lang, storage, line, exp, actual] for line, exp, actual in
                        zip(("restart L hall", "restart L loft"), want, follow_up, strict=True))
            print(lang, storage, "version", ask(cmd, ["V"])[0])
        for i in range(3):
            db = tmp / f"race-{lang}-{i}.db"
            cmd = [*command, "sqlite", str(db)]
            assert ask(cmd, ["L hall"]) == ["LIST -"]
            children = [subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                         stderr=subprocess.PIPE, text=True) for _ in range(2)]
            for child, id in zip(children, ("x", "y"), strict=True):
                child.stdin.write(f"R {id} hall 5 20\n")
                child.stdin.flush()
            answers = []
            for child in children:
                out, error = child.communicate(timeout=15)
                assert child.returncode == 0 and not error
                answers.append(out.strip())
            assert sorted(answers) == ["BOOKED", "BUSY"], answers
            winner = "x" if answers[0] == "BOOKED" else "y"
            assert ask(cmd, ["L hall"]) == [f"LIST {winner}"]
            rows.append([lang, "sqlite", f"race-{i}", "one winner", winner])
    with (ROOT / "evidence/observations.csv").open("w", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(["language", "storage", "scenario", "expected", "actual"])
        writer.writerows(rows)
    print("68 booking observations, 8 restart checks and 6 two-process SQLite trials passed")


if __name__ == "__main__":
    main()
