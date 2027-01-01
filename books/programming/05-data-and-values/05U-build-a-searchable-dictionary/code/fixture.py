from pathlib import Path
import random

root=Path(__file__).resolve().parent.parent/"data"
stems=("anti","bio","comp","data","graph","micro","mono","trans")
def identifier(n):
    s=""
    for _ in range(3):
        s=chr(97+n%26)+s
        n//=26
    return s
words=[stem+identifier(i) for stem in stems for i in range(512)]
rng=random.Random(105350)
rng.shuffle(words)
queries=words[:1600]+["zzz"+identifier(i) for i in range(1600)]
rng.shuffle(queries)
prefixes=[*stems,"antia","bioaa","grapha","monob","trans","x","zz",""]
for name,items in (("words",words),("queries",queries),("prefixes",prefixes)):
    (root/(name+".txt")).write_text("".join(x+"\n" for x in items),encoding="ascii")
