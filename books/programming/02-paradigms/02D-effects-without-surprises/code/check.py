"""Generate the full small trace space and check both handlers independently."""
import argparse
from itertools import product
from pathlib import Path
import subprocess

ALPHABET = "+-!"


def tests():
    for initial in (-1000000,-7,0,11,1000000):
        for n in range(7):
            for ops in product(ALPHABET, repeat=n):
                yield initial,"".join(ops)


def expected(start, trace):
    prefix, mark, _ = trace.partition("!")
    delta = prefix.count("+") - prefix.count("-")
    return start, trace, "cancel" if mark else "ok", start+delta, start if mark else start+delta


def main():
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument("haskell",type=Path);cli.add_argument("ocaml",type=Path);cli.add_argument("ocamlrun",type=Path)
    cli.add_argument("output",type=Path)
    a=cli.parse_args()
    a.output.mkdir(exist_ok=True,parents=True)
    entries=list(tests())
    fixture=a.output/"traces.csv"
    fixture.write_text("".join(f"{start},{t}\n" for start,t in entries))
    rows=[expected(start,t) for start,t in entries]
    encoded="".join(",".join(map(str,row))+"\n" for row in rows).encode()
    for command in ([a.haskell.resolve()],[a.ocamlrun.resolve(),a.ocaml.resolve()]):
        actual=subprocess.check_output([*command,fixture],timeout=12)
        assert actual==encoded,(command,"trace disagreement")
        for bad in ("0,*\n", "1000001,+\n", "0,+,extra\n", "0,"+"+"*10001+"\n"):
            bad_path=a.output/"invalid.csv"
            bad_path.write_text(bad)
            assert subprocess.run([*command,bad_path],capture_output=True,timeout=12).returncode!=0
    diff=[r for r in rows if r[3]!=r[4]]
    shortest=min(len(r[1]) for r in diff)
    minimal=sorted({r[1] for r in diff if len(r[1])==shortest})
    assert shortest==2 and minimal==["+!","-!"]
    (a.output/"common.csv").write_bytes(encoded)
    print(f"{len(rows)} matching rows; {len(diff)} handler-order disagreements.")
    print(f"Shortest length {shortest}: {minimal}. Four negative inputs rejected by each executable.")


if __name__=="__main__":
    main()
