import csv
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

root=Path(__file__).resolve().parent.parent
def series(words,query,prefix):
    values=sorted(set(words))
    base=set(values)
    return [str(int(q in base)) for q in query]+[
        "".join(w+"," for w in values if w.startswith(p)) for p in prefix]

def write_file(path,values):
    path.write_text("".join(v+"\n" for v in values),encoding="ascii")

def run():
    commands=[("Python",[sys.executable,"-B",str(root/"code"/"dictionary.py")]),("C++",[sys.argv[1]])]
    words=(root/"data"/"words.txt").read_text().splitlines()
    queries=(root/"data"/"queries.txt").read_text().splitlines()
    prefixes=(root/"data"/"prefixes.txt").read_text().splitlines()
    datasets=[
      (words,queries,prefixes),
      (["car","cart","carbon","cab","dog","car"],["car","ca","cart","dog",""],["","car","ca","z","cart"]),
      ([],["","a"],["","a"]),
    ]
    counts={}
    rows=[]
    with TemporaryDirectory() as tmp:
        files=[Path(tmp)/x for x in ("w","q","p")]
        for lang,cmd in commands:
            for mode in ("sorted","trie","hash"):
                for values in datasets:
                    for path,lines in zip(files,values):write_file(path,lines)
                    actual=subprocess.check_output(cmd+[*map(str,files),mode,"check"],text=True).splitlines()
                    assert actual==series(*values),(lang,mode)
                print(lang,mode,"complete oracle agreement (membership and ordered prefix results)")
                args=[str(root/"data"/name) for name in ("words.txt","queries.txt","prefixes.txt")]
                expected=series(words,queries,prefixes)
                hits=sum(map(int,expected[:len(queries)]))
                matches=sum(p.count(",") for p in expected[len(queries):])
                for line in subprocess.check_output(cmd+args+[mode,"bench"],text=True).splitlines():
                    method,trial,memory,lookup,prefix,n,m=line.split(",")
                    assert method==mode and int(n)==hits and int(m)==matches
                    rows.append((lang,method,trial,memory,lookup,prefix,n,m))
        for lang,cmd in commands:
            for bad in ("ABC","a b","x"*33):
                write_file(files[0],[bad])
                rejected=subprocess.run(cmd+[*map(str,files),"trie","check"],capture_output=True)
                assert rejected.returncode and b"expected at most 32 lowercase ASCII letters" in rejected.stderr, (lang,bad)
    with Path(sys.argv[2]).open("w",newline="") as f:
        w=csv.writer(f)
        w.writerow(("language","index","trial","retained_bytes","membership_ns","prefix_ns","hits","matches"))
        w.writerows(rows)

if __name__=="__main__":
    run()

