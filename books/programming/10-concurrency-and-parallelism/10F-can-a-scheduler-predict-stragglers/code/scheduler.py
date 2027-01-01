import csv
import sys
from collections import defaultdict
from dataclasses import dataclass

HEADER = ["scenario","id","release","home","class","cost"]
OUTPUT = ["scenario","policy","id","release","home","worker","cost","estimate","start","finish"]
COHORTS = ("steady","bursty","drift")
TEAM = 4
AGE = 24

@dataclass
class Job:
    id: int
    release: int
    home: int
    label: str
    cost: int

def load(path):
    sets = defaultdict(list)
    ids = set()
    with open(path, newline="", encoding="utf8") as handle:
        reader = csv.reader(handle)
        if next(reader) != HEADER:
            raise ValueError("invalid header")
        for name, id_field, release, home, label, cost in reader:
            job = Job(int(id_field), int(release), int(home), label, int(cost))
            if (job.id < 0 or not 0 <= job.release <= 100000 or not 0 <= job.home < TEAM
                or not 1 <= job.cost <= 100 or not job.label or job.id in ids):
                raise ValueError("invalid job identity or bounds")
            ids.add(job.id)
            sets[name].append(job)
    if set(sets) != {"train", *COHORTS}:
        raise ValueError("training and three test cohorts required")
    latest = max(j.release+j.cost for j in sets["train"])
    if any(j.release <= latest for name in COHORTS for j in sets[name]):
        raise ValueError("training overlaps test")
    return sets

def fit(training):
    groups = defaultdict(list)
    for job in training:
        groups[job.label].append(job.cost)
    return {g: sum(xs)//len(xs) for g,xs in groups.items()}, (
        sum(j.cost for j in training)//len(training))

def play(name, policy, jobs, means, overall):
    now = 0
    end = [0]*TEAM
    todo = sorted(jobs,key=lambda item:(item.release,item.id))
    def guess(item):
        return means.get(item.label,overall)
    while todo:
        for cpu, available in enumerate(end):
            if available > now:
                continue
            ready = [j for j in todo if j.release <= now]
            if not ready:
                continue
            if policy == "predict":
                selected = ready[0] if now-ready[0].release >= AGE else max(ready,key=guess)
            else:
                own = [j for j in ready if j.home==cpu]
                if own:
                    selected = own[-1]
                else:
                    order = [(cpu+delta)%TEAM for delta in range(1,TEAM)]
                    selected = min(ready,key=lambda j: (order.index(j.home),j.release,j.id))
            end[cpu] = now + selected.cost
            yield (name,policy,selected.id,selected.release,selected.home,cpu,
                   selected.cost,guess(selected),now,end[cpu])
            todo.remove(selected)
        if todo:
            now = min(t for t in [*end,*(j.release for j in todo)] if t > now)

def main(path):
    data = load(path)
    means, fallback = fit(data["train"])
    writer = csv.writer(sys.stdout,lineterminator="\n")
    writer.writerow(OUTPUT)
    for name in COHORTS:
        for policy in ("steal","predict"):
            writer.writerows(play(name,policy,data[name],means,fallback))

if __name__ == "__main__":
    main(sys.argv[1])
