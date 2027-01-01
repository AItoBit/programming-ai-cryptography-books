"""Build data independently from declared dimensions and verify output identity."""
import csv
import io
import subprocess
import sys
from pathlib import Path
from PIL import Image

binary, raced, code, work, edition = map(Path, sys.argv[1:])
code, edition = code.resolve(), edition.resolve()
work.mkdir()
products = []
for i in range(56):
    format = "png" if i < 36 else "jpeg"
    width, height = i % 13 + 1, (3 * i) % 17 + 1
    path = f"image,{i:02}.{format}"
    Image.new("RGB", (width, height), (17, i, 101)).save(work / path, format)
    products.append((path, format, width, height, "ok"))
products.extend(products[i] for i in [0, 35, 36, 55])
(work / "broken.png").write_bytes(b"this is not an image")
(work / "empty.jpeg").touch()
products.extend((name, "", 0, 0, error) for name, error in
                [("broken.png","invalid"), ("empty.jpeg","invalid"),
                 ("absent.png","missing"), ("never.jpeg","missing")])
header = ["id","path","format","width","height","status"]
expected = [header, *[[str(i), row[0], row[1], str(row[2]), str(row[3]), row[4]]
                     for i,row in enumerate(products)]]
(work / "manifest").write_text("".join(f"{row[0]}\n" for row in products))
(work / "empty-manifest").touch()
(work / "bad-manifest").write_text("\n")
def call(command, n, manifest):
    return subprocess.run([*map(str,command),str(n),manifest],check=False,cwd=work,
                          stdout=subprocess.PIPE,stderr=subprocess.PIPE,text=True,timeout=30)
def check(command, n, manifest, expected):
    done = call(command,n,manifest)
    assert done.returncode == 0, done.stderr
    assert not done.stderr, done.stderr
    assert list(csv.reader(io.StringIO(done.stdout))) == expected
    return done.stdout

for name,command in [("go",[binary]),("python",[sys.executable,code/"metadata.py"])]:
    for n in (1,2,4,8):
        data = check(command,n,"manifest",expected)
        (edition / f"{name}-{n}.csv").write_text(data)
    check(command,8,"empty-manifest",[header])
    for n,manifest in [(0,"manifest"),(65,"manifest"),(2,"bad-manifest")]:
        out = call(command,n,manifest)
        assert out.returncode != 0 and not out.stdout and out.stderr
    print(f"{name}: four 64-row runs, one empty run, three negative checks")
check([raced],8,"manifest",expected)
print("Go race detector passed the eight-worker corpus")
