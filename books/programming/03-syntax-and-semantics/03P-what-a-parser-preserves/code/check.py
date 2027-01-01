"""Recheck independently generated trees, golden outputs and byte recovery."""
import argparse
from collections import Counter
import json
from pathlib import Path
import random
import re
import subprocess
from tempfile import TemporaryDirectory

RULES = re.compile(
    rb"(?P<W>[ \t\r\n\f]+)|(?P<C>\#[^\r\n]*)|"
    rb"(?P<A>[A-Za-z][A-Za-z0-9_]*)|(?P<punct>[()+])|(?P<X>[\s\S])"
)
SPAN = re.compile(r"(.):(\d+)-(\d+)")
TRIVIA = [b"", b" \t", b"\f", b"# comment\r\n", b" # \xc3\xa9\n", b"\r\n"]

def lexical_reference(source):
    return ",".join(
        f"{match.group().decode() if match.lastgroup == 'punct' else match.lastgroup}:"
        f"{match.start()}-{match.end()}"
        for match in RULES.finditer(source)
    )

def generated(seed, count):
    rng = random.Random(seed)
    for case in range(count):
        source = bytearray()
        def write(data):
            start = len(source)
            source.extend(data)
            return start
        def tree(depth):
            lo = len(source)
            if not depth or rng.randrange(3) == 0:
                write(rng.choice([b"a", b"item_2", b"Z39"]))
                return f"A:{lo}-{len(source)}"
            write(b"(")
            write(rng.choice(TRIVIA))
            left_start = len(source)
            left = tree(depth-1)
            op = None
            if rng.randrange(3) != 0:
                write(rng.choice(TRIVIA))
                op = write(b"+")
                write(rng.choice(TRIVIA))
                right = tree(depth-1)
                inside = f"P:{left_start}-{len(source)}@{op}({left},{right})"
            else:
                inside = left
            write(rng.choice(TRIVIA))
            write(b")")
            return f"G:{lo}-{len(source)}({inside})"
        write(rng.choice(TRIVIA))
        answer = tree(3)
        valid = bytes(source)
        invalid = valid+b"\n@"
        for name, data, expected in [
            (f"generated-{case}-valid", valid, "ok:"+answer),
            (f"generated-{case}-invalid", invalid, f"unexpected:{len(valid)+1}"),
        ]:
            yield {"id": name, "source_hex": data.hex(), "expected": expected+"|"+lexical_reference(data)}

def check_recovery(source, report):
    suffix = report.partition("|")[2]
    cursor = 0
    chunks = []
    for label in suffix.split(",") if suffix else ():
        match = SPAN.fullmatch(label)
        assert match, label
        _, lo, hi = match.groups()
        lo, hi = int(lo), int(hi)
        assert lo == cursor and lo < hi <= len(source)
        chunks.append(source[lo:hi])
        cursor = hi
    assert b"".join(chunks) == source and cursor == len(source)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("corpus", type=Path)
    ap.add_argument("--ocaml", nargs="+", required=True)
    ap.add_argument("--rust", nargs="+", required=True)
    ap.add_argument("--racket", nargs="+", required=True)
    ap.add_argument("--report", type=Path, required=True)
    args = ap.parse_args()
    golden = [json.loads(row) for row in args.corpus.read_text().splitlines()]
    cases = golden + list(generated(seed=30817, count=120))
    sources = [bytes.fromhex(c["source_hex"]) for c in cases]
    expected = [c["expected"] for c in cases]
    with TemporaryDirectory() as temp:
        files = []
        for i, source in enumerate(sources):
            file = Path(temp) / f"{i}.expr"
            file.write_bytes(source)
            files.append(str(file))
        with args.report.open("w", encoding="utf-8") as report:
            for language, command in [("OCaml",args.ocaml),("Rust",args.rust),("Racket",args.racket)]:
                actual = subprocess.check_output(command + files, text=True).splitlines()
                assert len(actual) == len(cases), language
                for sample, source, observed, want in zip(cases,sources,actual,expected):
                    assert observed == want, (language, sample["id"], observed, want)
                    check_recovery(source, observed)
                    report.write(json.dumps(dict(language=language,id=sample["id"],output=observed))+"\n")
                print(f"{language}: {len(golden)} golden and {len(cases)-len(golden)} generated cases matched; recovered all input bytes.")
    print("Expected outcomes:", ", ".join(f"{k}={v}" for k,v in sorted(Counter(x.partition(":")[0] for x in expected).items())))

if __name__ == "__main__":
    main()

