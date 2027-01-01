"""Render medians and 10th–90th percentile intervals from native measurements."""
from collections import defaultdict
from pathlib import Path
import csv
from statistics import median, quantiles

root = Path("data")
groups = defaultdict(list)
for key in ("c", "zig"):
    with (root/f"{key}-pauses.csv").open() as stream:
        for row in csv.DictReader(stream):
            n, live, trial, ns = (int(row[k]) for k in ("occupied","live","trial","ns"))
            assert n in (64,128,192,256) and live == n//2 and 0 <= trial < 48 and ns > 0
            groups[key,n].append((trial,ns))
assert len(groups) == 8
summary = {}
for bench, observations in groups.items():
    assert {t for t,v in observations} == set(range(48)) and len(observations)==48
    values = [v for _,v in observations]
    q = quantiles(values,n=10,method="inclusive")
    summary[bench] = median(values),q[0],q[8]
with (root/"summary.csv").open("w",newline="") as f:
    w=csv.writer(f,lineterminator="\n")
    w.writerow(("implementation","occupied","median_ns","p10_ns","p90_ns"))
    for (key,n),values in sorted(summary.items()):
        w.writerow((key,n,*values))

ceiling = max(y[2] for y in summary.values())
height=270
y=lambda value: 305-height*value/ceiling
svg=['<svg xmlns="http://www.w3.org/2000/svg" width="590" height="375" viewBox="0 0 590 375" role="img" aria-label="Measured pauses with median and percentile intervals">',
     '<rect width="590" height="375" fill="white"/>',
     '<g font-family="sans-serif" font-size="13" fill="#183040">',
     '<text x="38" y="22">Collector pause, nanoseconds</text>',
     '<path d="M70 35 V305 H548" stroke="#183040" fill="none"/>']
for factor in (0,.25,.5,.75,1):
    vertical=y(ceiling*factor)
    svg.append(f'<path d="M70 {vertical:.2f} H548" stroke="#dde5e8"/>')
    svg.append(f'<text x="66" y="{vertical+5:.2f}" text-anchor="end">{ceiling*factor:.0f}</text>')
for i,n in enumerate((64,128,192,256)):
    x=121+i*118
    svg.append(f'<text x="{x}" y="329" text-anchor="middle">{n}</text>')
    for name,color,offset in (("c","#16607a",-11),("zig","#ac4528",11)):
        med,lo,hi=summary[name,n]
        at=x+offset
        svg.append(f'<path d="M{at} {y(lo):.2f} V{y(hi):.2f}" stroke="{color}" stroke-width="2"/>')
        svg.append(f'<circle cx="{at}" cy="{y(med):.2f}" r="4" fill="{color}"/>')
svg.extend(('<text x="70" y="354">Occupied slots before sweep</text>',
            '<text x="377" y="354" fill="#16607a">C</text>',
            '<text x="411" y="354" fill="#ac4528">Zig</text>',
            '<text x="445" y="354">median, P10–P90</text>',
            '</g></svg>'))
(root/"pauses.svg").write_text("\n".join(svg)+"\n")
print("384 native pauses summarized and charted.")
