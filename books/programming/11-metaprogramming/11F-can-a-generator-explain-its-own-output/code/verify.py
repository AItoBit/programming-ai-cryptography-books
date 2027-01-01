import csv
from pathlib import Path
import subprocess
import sys

rust, javascript, output, work = map(Path,sys.argv[1:])
tools = ([str(rust)],["node",str(javascript)])
corpus=output/"cases"
corpus.mkdir(exist_ok=True)
summary=[]
archive=[]
for kind in ("linear","duplicate"):
    for depth in (0,1,2,4,8,12,16):
        previous=None
        for version,comment in enumerate(("seed","é🙂 adjusted")):
            prefix=("#"+comment+"\n").encode()
            wrappers=list("W"*depth)
            if kind=="duplicate" and depth:
                wrappers[depth//2]="D"
            raw=prefix+"".join(w+"[" for w in wrappers).encode()+b"ERROR"+b"]"*depth
            name=f"{kind}-{depth:02}-{version}"
            path=corpus/(name+".src");path.write_bytes(raw)
            results=[subprocess.run([*cmd,str(path)],check=True,capture_output=True,text=True,timeout=10).stdout for cmd in tools]
            assert results[0]==results[1],name
            archive.append(f"=== {name} ===\n"+results[0])
            rows=[row.split("\t") for row in results[0].splitlines()]
            text=rows[0][1].encode()
            start=raw.index(b"ERROR")
            assert rows[1]==["chain","+".join(str(len(prefix)+2*i) for i in range(depth))]
            copied=[]; end=0; diagnoses=[]
            for item in rows[2:]:
                if item[0]=="map":
                    role=item[1];a,b,p,q,d=map(int,item[2:])
                    assert a==end and a<b and 0<=p<q<=len(raw);end=b
                    if role=="copy":
                        assert (p,q,d)==(start,start+5,depth)
                        assert text[a:b]==raw[p:q]
                        copied.append((a,b))
                    else:
                        assert p==len(prefix)+2*d and q==len(raw)-d
                else:
                    a,b,p,q,root,finish=map(int,item[1:])
                    assert (p,q,root,finish)==(start,start+5,len(prefix),len(raw))
                    diagnoses.append((a,b))
            assert end==len(text) and len(copied)==(2**wrappers.count("D"))
            assert diagnoses==copied
            if previous is not None:
                assert start-previous==len(prefix)-len("#seed\n".encode())
            previous=start
            summary.append((name,depth,version,len(diagnoses),start,start+5,len(raw)-len(prefix)-5))
valid=work/"valid.src";valid.write_bytes(b"W[ok]")
for cmd in tools:
    assert "\ndiag\t" not in subprocess.run([*cmd,str(valid)],check=True,capture_output=True,
                                         text=True,timeout=10).stdout
for bad in (b"W[ERROR",b"W["*17+b"ERROR"+b"]"*17,b"D[D[D[x]]]",b"non-ascii!",b"#\xff\nx"):
    path=work/"bad.src";path.write_bytes(bad)
    for cmd in tools:
        out=subprocess.run([*cmd,str(path)],capture_output=True,text=True,timeout=10)
        assert out.returncode and not out.stdout
(output/"maps.txt").write_text("".join(archive))
with (output/"precision.csv").open("w",newline="") as fp:
    writer=csv.writer(fp,lineterminator="\n")
    writer.writerow(["case","depth","edited","diagnoses","leaf_start","leaf_end","coarse_extra_bytes"])
    writer.writerows(summary)
assert len(summary)==28 and sum(row[3] for row in summary)==40
print("28 original/edited fixtures and 40 exact diagnostic spans agreed in Rust and TypeScript.")
print("A valid leaf generated no diagnostic; five invalid source cases failed before output in both implementations.")
