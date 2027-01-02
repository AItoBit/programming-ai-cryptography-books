import csv
import itertools
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CFG = json.loads((ROOT / "data/parameters.json").read_text())
OUT = ROOT / "evidence"


def parse(rows, names):
    result = {}
    for row in rows:
        i, a, b, count = int(row["epoch"]), row["src"], row["dst"], int(row["count"])
        if i < 0 or a not in names or b not in names or a == b or count <= 0:
            raise ValueError("invalid trace edge")
        result.setdefault(i, []).append((a, b, count))
    if not result or sorted(result) != list(range(len(result))):
        raise ValueError("trace epochs must be consecutive and nonempty")
    return [result[i] for i in range(len(result))]


def assignments(names, nodes, capacity):
    if len(set(names)) != len(names) or len(set(nodes)) != len(nodes) or capacity <= 0:
        raise ValueError("invalid capacity or duplicate identity")
    result = []
    for choices in itertools.product(nodes, repeat=len(names)):
        if all(choices.count(node) <= capacity for node in nodes):
            result.append(dict(zip(names, choices, strict=True)))
    if not result:
        raise ValueError("placement infeasible")
    return result


def statistics(placement, incumbent, edges):
    count = sum(n for _, _, n in edges)
    cross = sum(n for a,b,n in edges if placement[a] != placement[b])
    local = count - cross
    moves = sum(placement[x] != incumbent[x] for x in placement)
    delay = local * CFG["local_delay"] + cross * CFG["cross_delay"]
    p95 = CFG["local_delay"] if 100 * local >= 95 * count else CFG["cross_delay"]
    migration = CFG["migration_cost"] * moves
    return dict(requests=count, cross=cross, delay=delay, p95=p95,
                nodes_changed=moves, migration=migration, score=delay + migration)


def choose(candidates, incumbent, edges):
    def key(candidate):
        result = statistics(candidate, incumbent, edges)
        return result["score"], result["nodes_changed"], tuple(candidate.values())
    return min(candidates, key=key)


def main():
    names, nodes = CFG["components"], CFG["nodes"]
    for invalid in ([{"epoch":0,"src":"a","dst":"bad","count":1}], []):
        try:
            parse(invalid, names)
        except ValueError:
            pass
        else:
            raise AssertionError("invalid trace accepted")
    try:
        assignments(names,nodes,1)
    except ValueError:
        pass
    else:
        raise AssertionError("infeasible capacity accepted")
    with (ROOT / "data/trace.csv").open() as stream:
        phases = parse(csv.DictReader(stream), names)
    candidates = assignments(names, nodes, CFG["capacity"])
    fixed = min(candidates, key=lambda pos: statistics(pos,pos,phases[0])["delay"])
    prev = fixed
    rows = []
    for epoch, edges in enumerate(phases):
        current = choose(candidates,prev,edges)
        assert statistics(current,prev,edges)["score"] <= statistics(prev,prev,edges)["score"]
        rows.append(dict(policy="static",epoch=epoch,placement=fixed,**statistics(fixed,fixed,edges)))
        rows.append(dict(policy="adaptive",epoch=epoch,placement=current,**statistics(current,prev,edges)))
        prev = current
    baseline = [r for r in rows if r["policy"] == "static"]
    adaptive = [r for r in rows if r["policy"] == "adaptive"]
    assert [x["cross"] for x in baseline] == [14,162,30]
    assert [x["cross"] for x in adaptive] == [14,14,38]
    assert [x["nodes_changed"] for x in adaptive] == [0,2,0]
    assert [x["migration"] for x in adaptive] == [0,600,0]
    with (OUT / "projections.csv").open("w",newline="") as stream:
        w = csv.DictWriter(stream,fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    (OUT / "placements.json").write_text(json.dumps(rows, indent=2) + "\n")
    print("6 projected rows from 3 input epochs; exhaustive choice among",len(candidates),"placements")
    for baseline, adaptive in zip(baseline, adaptive, strict=True):
        print("epoch",baseline["epoch"],"cross",baseline["cross"],adaptive["cross"],
              "static/adaptive total",baseline["score"],adaptive["score"],"moves",adaptive["nodes_changed"])


if __name__ == "__main__":
    main()
