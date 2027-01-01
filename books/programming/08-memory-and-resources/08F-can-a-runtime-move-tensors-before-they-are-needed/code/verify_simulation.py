"""An absolute-time event oracle for the emitted dimensionless traces."""
import csv
import itertools
import sys

sizes = [4096, 8192, 16385, 32769]

def validate(group):
    clock = 0
    known_ids = []
    loaded = None
    transfer = None
    for index, row in enumerate(group):
        tensor, batch = row["id"], row["batch"]
        begin = clock
        copied = wasted = hit = 0
        if transfer is not None:
            target, finishes = transfer
            clock = max(clock, finishes)
            if target == tensor:
                loaded = target
                hit = 1
            else:
                wasted += sizes[target] * 4
            transfer = None
        if loaded != tensor:
            copied += sizes[tensor] * 4
            clock += 2 + (sizes[tensor] + 255)//256
            loaded = tensor
        start_compute = clock
        known_ids.append(tensor)
        tail = known_ids[-3:]
        guess = -1
        if row["policy"] == "reuse" and len(tail) == 3:
            left, middle, right = tail
            if left == right and middle != right:
                guess = middle
                copied += sizes[guess] * 4
                transfer = guess, clock + 2 + (sizes[guess]+255)//256
        clock += 3 + batch * ((sizes[tensor]+1023)//1024)
        drain = 0
        if index == len(group)-1 and transfer is not None:
            wasted += sizes[transfer[0]] * 4
            drain = max(0, transfer[1] - clock)
        actual = tuple(row[k] for k in ("step", "guess", "stall_units", "copy_bytes", "waste_bytes", "hit"))
        expected = index, guess, start_compute - begin + drain, copied, wasted, hit
        if actual != expected:
            raise ValueError(f"{row['workload']} {row['policy']} {index}: {actual} != {expected}")

with open(sys.argv[1]) as source:
    reader = csv.DictReader(source)
    entries = [{k:(v if k in {"policy","workload"} else int(v)) for k,v in row.items()} for row in reader]
assert len(entries) == 384
totals = {}
for key, group in itertools.groupby(entries, lambda row:(row["workload"], row["policy"])):
    batch = list(group)
    assert len(batch) == 64
    validate(batch)
    totals[key] = tuple(sum(row[k] for row in batch) for k in ("stall_units","copy_bytes","waste_bytes","hit"))
assert len(totals) == 6
assert totals["repeating","reuse"][0] < totals["repeating","demand"][0]
assert totals["shifted","reuse"][0] > totals["shifted","demand"][0]
assert totals["scan","reuse"] == totals["scan","demand"]
print("workload,policy,simulated_stall_units,copy_bytes,waste_bytes,hits")
for key, row in totals.items():
    print(*key, *row, sep=",")
