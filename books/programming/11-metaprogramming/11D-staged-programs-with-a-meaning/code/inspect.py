import csv
from pathlib import Path
import subprocess
import sys

src, work = map(Path,sys.argv[1:])
assert len(list(src.glob("degree_*.ml"))) == 17
reader = csv.DictReader((src/"syntax.csv").read_text().splitlines())
rows = []
for r in reader:
    degree = int(r["degree"])
    name = f"degree_{degree:02}"
    original = src/(name+".ml")
    executable_text = original.read_bytes()
    assert executable_text.startswith(b"let polynomial = (") and int(r["coefficients"]) == degree + 1
    assert int(r["body_ast_nodes"]) == 1+4*(degree+1)
    # Compile the actual printed OCaml term, including the wrapper.
    copied = work/(name+".ml")
    copied.write_bytes(executable_text)
    subprocess.run(["ocamlc","-c","-o",str(work/(name+".cmo")),str(copied)],check=True,timeout=20)
    size=(work/(name+".cmo")).stat().st_size
    assert size>0
    rows.append([degree,degree+1,1+4*(degree+1),len(executable_text),size])

# Link and run a representative emitted function separately from Runcode.
work.joinpath("standalone.ml").write_text("let () = if Degree_00.polynomial 3 <> 1 then exit 1\n")
subprocess.run(["ocamlc","-I",str(work),"-o",str(work/"check"),str(work/"degree_00.cmo"),
                str(work/"standalone.ml")],check=True,timeout=20)
subprocess.run([str(work/"check")],check=True,timeout=20)
p=src/"code-size.csv"
with p.open("w",newline="") as file:
    writer=csv.writer(file,lineterminator="\n")
    writer.writerow(["degree","coefficients","body_ast_nodes","source_bytes","bytecode_object_bytes"])
    writer.writerows(rows)
print(p.read_text(),end="")
print("17 generated files recompiled and the degree-zero module was linked and executed.")
