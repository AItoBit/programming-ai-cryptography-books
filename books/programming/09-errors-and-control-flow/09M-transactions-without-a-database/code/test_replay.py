"""Run separate processes and compare every intermediate tree with a reference."""
import csv
import subprocess
import sys
import tempfile
from pathlib import Path

plan_file = Path("data/plan.csv").resolve()
with plan_file.open() as fp:
    plan = [tuple(row) for row in csv.reader(fp)]
before = {source: bytes([0, 255, index]) + source.encode() for index, (source, _) in enumerate(plan)}
final = {target: before[source] for source, target in plan}


def call(program, *args, code=0):
    result = subprocess.run([*program, *map(str,args)], text=True, capture_output=True, timeout=20)
    assert result.returncode == code, (program, args, result.returncode, result.stdout, result.stderr)
    return result.stderr


def snapshot(path):
    return {p.name: p.read_bytes() for p in path.iterdir()}


programs = ([sys.argv[1]], ["dotnet", sys.argv[2]])
for program in programs:
    for after in range(len(plan)+1):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            for name, payload in before.items():
                (root/name).write_bytes(payload)
            call(program, "start", root, plan_file, after, code=75)
            expected = {**before, ".rename-journal":plan_file.read_bytes()}
            for source, target in plan[:after]:
                expected[target] = expected.pop(source)
            assert snapshot(root) == expected, (after, snapshot(root))
            call(program, "resume", root)
            assert snapshot(root) == final
            call(program, "resume", root)
            assert snapshot(root) == final
    # Complete normally, including an empty second resume.
    with tempfile.TemporaryDirectory() as work:
        root = Path(work)
        for name, payload in before.items():
            (root/name).write_bytes(payload)
        call(program, "start", root, plan_file)
        assert snapshot(root) == final
    for mode in ("occupied", "missing", "duplicate", "traversal", "orphan", "resume-conflict", "stop-outside"):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work) / "files"
            root.mkdir()
            malformed = Path(work) / "plan.csv"
            for name, payload in before.items():
                (root/name).write_bytes(payload)
            request = ("start",root,plan_file)
            if mode == "occupied":
                (root/plan[0][1]).write_bytes(b"pre-existing")
            elif mode == "missing":
                (root/plan[1][0]).unlink()
            elif mode == "duplicate":
                malformed.write_text("alpha.in,first.out\nbeta.in,first.out\n")
                request = ("start",root,malformed)
            elif mode == "traversal":
                malformed.write_text("alpha.in,../first.out\n")
                request = ("start",root,malformed)
            elif mode == "orphan":
                (root/".rename-stage").write_bytes(b"partial")
                request = ("resume",root)
            elif mode == "resume-conflict":
                call(program,"start",root,plan_file,1,code=75)
                (root/plan[1][1]).write_bytes(b"conflict")
                request = ("resume",root)
            else:
                request = ("start",root,plan_file,99)
            initial = snapshot(root)
            assert call(program,*request,code=1).strip()
            assert snapshot(root) == initial, mode
    print(program[0].split("/")[-1]+": four interrupted prefixes, one normal run and seven rejections checked")
