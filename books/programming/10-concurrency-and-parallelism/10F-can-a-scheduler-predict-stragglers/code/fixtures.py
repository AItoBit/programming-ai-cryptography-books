import csv
from collections import defaultdict
from pathlib import Path
import subprocess
import sys

binary, work, result = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
rows = []
for i in range(60):
    label, center = [("short",3),("medium",7),("long",15)][i%3]
    rows.append(("train",i,3*i,i%4,label,center+i%3))
for c,name in enumerate(("steady","bursty","drift")):
    for i in range(96):
        k=(i*7+i//4)%3
        label,center=[("short",3),("medium",7),("long",15)][k]
        if name=="drift": center=[17,9,4][k]
        if i%19==0:
            label,center="novel",11
        t=500 + (i*2 if name=="steady" else 24*(i//12))
        rows.append((name,60+96*c+i,t,0 if i%7<5 else i%4,label,center+i%4))

def write(path, entries):
    with path.open("w",newline="") as handle:
        writer=csv.writer(handle,lineterminator="\n")
        writer.writerow(["scenario","id","release","home","class","cost"])
        writer.writerows(entries)

path=result/"traces.csv"
write(path,rows)
commands = ([binary],[sys.executable,"code/scheduler.py"])
out=[]
for command in commands:
    r=subprocess.run([*command,str(path)],check=True,capture_output=True,text=True,timeout=15)
    out.append(r.stdout)
assert out[0]==out[1],"Go and Python traces differ"
(result/"dispatch.csv").write_text(out[0])
plan=defaultdict(list)
source={int(row[1]):row for row in rows if row[0]!="train"}
for line in csv.DictReader(out[0].splitlines()):
    plan[line["scenario"],line["policy"]].append(line)
assert len(plan)==6
summaries=[]
for (cohort,policy), events in sorted(plan.items()):
    expect={i for i,s in source.items() if s[0]==cohort}
    seen={int(e["id"]) for e in events}
    assert len(events)==96 and seen==expect
    cpus=[0]*4
    delays,turns,errors=[],[],[]
    for e in events:
        id,release,home,worker,cost,estimate,start,end=(int(e[s]) for s in
          ("id","release","home","worker","cost","estimate","start","finish"))
        assert (release,home,cost)==(source[id][2],source[id][3],source[id][5])
        assert 0<=worker<4 and start>=max(release,cpus[worker]) and end==start+cost
        cpus[worker]=end
        delays.append(start-release)
        turns.append(end-release)
        errors.append(abs(estimate-cost))
    ordered=sorted(turns)
    summaries.append([cohort,policy,96,max(cpus)-min(source[i][2] for i in expect),
                      ordered[(95*len(ordered)+99)//100-1],max(delays),
                      sum(t>=24 for t in delays),sum(errors)])
with (result/"summary.csv").open("w",newline="") as file:
    writer=csv.writer(file,lineterminator="\n")
    writer.writerow(["scenario","policy","jobs","makespan","p95_turnaround","max_wait",
                     "wait_at_least_24","absolute_error_sum"])
    writer.writerows(summaries)
print((result/"summary.csv").read_text(),end="")
for modified in (rows+[rows[0]], [tuple([*rows[0][:3],4,*rows[0][4:]]),*rows[1:]],
                 [*rows[:60],(rows[60][0],rows[60][1],5,*rows[60][3:]),*rows[61:]]):
    test=work/"invalid.csv";write(test,modified)
    for cmd in commands:
        done=subprocess.run([*cmd,str(test)],capture_output=True,text=True,timeout=15)
        assert done.returncode and not done.stdout
print("576 assignments checked across two simulators; three malformed traces rejected by each.")
