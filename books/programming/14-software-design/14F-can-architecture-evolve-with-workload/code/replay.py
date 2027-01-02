import csv
import json
import os
from pathlib import Path
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "evidence"


def kube(*args, payload=None):
    return subprocess.run(["kubectl", "--kubeconfig", os.environ["LAB_KUBECONFIG"], *args],
                          input=payload, capture_output=True, text=True, timeout=105, check=True).stdout


def deployment(name, node, namespace):
    label = {"app": name}
    return {"apiVersion":"apps/v1","kind":"Deployment","metadata":{"name":name,"namespace":namespace},
            "spec":{"replicas":1,"strategy":{"type":"Recreate"},"selector":{"matchLabels":label},
                    "template":{"metadata":{"labels":label},
                    "spec":{"nodeSelector":{"kubernetes.io/hostname":node},
                            "tolerations":[{"key":"node-role.kubernetes.io/control-plane",
                                            "operator":"Exists","effect":"NoSchedule"}],
                            "containers":[{"name":"placement-probe","image":"registry.k8s.io/pause:3.10",
                                           "imagePullPolicy":"IfNotPresent",
                                           "resources":{"requests":{"cpu":"1m","memory":"4Mi"}}}]}}}}


def main():
    actual = json.loads(kube("get","nodes","-o","json"))
    labels = sorted(row["metadata"]["labels"]["kubernetes.io/hostname"] for row in actual["items"])
    assert len(labels) == 2 and len(set(labels)) == 2
    nodes = dict(zip(("west","east"), labels, strict=True))
    (OUT / "cluster-nodes.json").write_text(json.dumps(nodes, indent=2) + "\n")
    projections = json.loads((OUT / "placements.json").read_text())
    rows = []
    for kind in ("static","adaptive"):
        namespace = "study-" + kind
        kube("create","namespace",namespace)
        last = {}
        for event in [x for x in projections if x["policy"] == kind]:
            expected = {name:nodes[location] for name,location in event["placement"].items()}
            manifest = {"apiVersion":"v1","kind":"List",
                        "items":[deployment(k,v,namespace) for k,v in expected.items()]}
            (OUT / f"{kind}-{event['epoch']}.json").write_text(json.dumps(manifest,indent=2) + "\n")
            begin = time.monotonic_ns()
            kube("apply","-f","-",payload=json.dumps(manifest))
            for name in sorted(expected):
                kube("-n",namespace,"rollout","status","deployment/"+name,"--timeout=75s")
            elapsed = time.monotonic_ns() - begin
            actual = json.loads(kube("-n",namespace,"get","pods","-o","json"))
            live = {p["metadata"]["labels"]["app"]: (p["spec"]["nodeName"],p["metadata"]["uid"])
                    for p in actual["items"] if not p["metadata"].get("deletionTimestamp")}
            assert {k:v[0] for k,v in live.items()} == expected, live
            transitions = sum(last[k][0] != live[k][0] for k in last)
            assert transitions == event["nodes_changed"], (last,live)
            assert all(last[k][1] != live[k][1] for k in last if last[k][0] != live[k][0])
            for k,(node,uid) in live.items():
                rows.append([kind,event["epoch"],k,node,uid,transitions,elapsed])
            last = live
            print("Kubernetes",kind,event["epoch"],"node changes",transitions,
                  "apply and readiness ns",elapsed)
        kube("delete","namespace",namespace,"--wait=false")
    with (OUT / "real_placements.csv").open("w",newline="") as stream:
        w = csv.writer(stream)
        w.writerow(["policy","epoch","component","node","pod_uid","epoch_moves","rollout_ns"])
        w.writerows(rows)
    print(len(rows), "actual pod placements confirmed on a local two-node Kubernetes cluster")


if __name__ == "__main__":
    main()
