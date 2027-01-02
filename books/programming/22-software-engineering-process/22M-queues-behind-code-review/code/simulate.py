"""Deterministic, nonpreemptive review queues."""
import csv
import random
import sys
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class Review:
    number: int
    arrival: int
    topic: int
    specialist: int
    generalist: int


def simulate(reviews, policy):
    if policy not in {"rotation", "expertise"}:
        raise ValueError("unknown assignment policy")
    free = [0, 0]
    previous = -1
    seen = set()
    for position, job in enumerate(reviews):
        if job.arrival < 0 or job.arrival < previous or job.number in seen:
            raise ValueError("require ordered arrivals and distinct identifiers")
        if job.topic not in (0, 1) or not 0 < job.specialist <= job.generalist:
            raise ValueError("require topics 0/1 and ordered positive durations")
        reviewer = position % 2 if policy == "rotation" else job.topic
        service = job.specialist if reviewer == job.topic else job.generalist
        start = max(free[reviewer], job.arrival)
        finish = start + service
        free[reviewer] = finish
        seen.add(job.number)
        previous = job.arrival
        yield (job.number, job.arrival, job.topic, reviewer, start, finish, service, start - job.arrival)


def generate(scenario, seed):
    rng = random.Random(seed)
    arrival = 0
    for number in range(96):
        if scenario == "burst" and number % 12 == 0:
            arrival += 33
        arrival += rng.randint(0, 3) if scenario == "burst" else rng.randint(3, 7)
        topic = int(rng.random() >= (0.86 if scenario == "skew" else 0.50))
        specialist = rng.randint(3, 8)
        yield Review(number, arrival, topic, specialist, specialist + rng.randint(4, 9))


def verify(reviews, observations, policy):
    assert len(observations) == len(reviews)
    free = [0, 0]
    totals = [0, 0]
    busy = [0, 0]
    wait_sum = 0
    for position, (job, result) in enumerate(zip(reviews, observations, strict=True)):
        number, arrival, topic, reviewer, start, finish, service, wait = result
        assert (number, arrival, topic) == (job.number, job.arrival, job.topic)
        assert reviewer == (position % 2 if policy == "rotation" else topic)
        assert service == (job.specialist if reviewer == topic else job.generalist)
        assert start == max(arrival, free[reviewer])
        assert 0 <= wait == start - arrival and finish == start + service
        free[reviewer] = finish
        totals[reviewer] += 1
        busy[reviewer] += service
        wait_sum += wait
    return (len(observations), wait_sum, *totals, *busy)


def run(output):
    output.mkdir(parents=True, exist_ok=True)
    with (output / "arrivals.csv").open("w", newline="") as inputs, (
        output / "events.csv"
    ).open("w", newline="") as events, (output / "oracle.csv").open("w", newline="") as oracle:
        input_writer, event_writer, oracle_writer = map(csv.writer, (inputs, events, oracle))
        input_writer.writerow(("scenario", "seed", "id", "arrival", "topic", "specialist", "generalist"))
        event_writer.writerow(
            ("scenario", "seed", "policy", "id", "arrival", "topic", "reviewer", "start", "finish", "service", "wait")
        )
        oracle_writer.writerow(("scenario", "seed", "policy", "reviews", "total_wait",
                                "load_a", "load_b", "busy_a", "busy_b"))
        for scenario in ("balanced", "burst", "skew"):
            for seed in range(1, 31):
                arrivals = tuple(generate(scenario, seed))
                for job in arrivals:
                    input_writer.writerow((scenario, seed, *vars(job).values()))
                for policy in ("expertise", "rotation"):
                    observed = tuple(simulate(arrivals, policy))
                    oracle_writer.writerow((scenario, seed, policy, *verify(arrivals, observed, policy)))
                    event_writer.writerows((scenario, seed, policy, *event) for event in observed)
    print("Verified 8,640 arrivals and 17,280 events across 180 policy runs.")


if __name__ == "__main__":
    run(Path(sys.argv[1]))
