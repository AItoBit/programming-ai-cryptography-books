# Can a Scheduler Predict Stragglers?

[PDF](pdf/10F.pdf) · [HTML](verso/10F.html) · [Verso](verso/) · [Lean](lean/Scheduler.lean)

[Go simulator](code/scheduler.go), [Python simulator](code/scheduler.py), [fixture generator and validator](code/fixtures.py), [chronological traces](data/traces.csv), [dispatch rows](data/dispatch.csv) and [summary](data/summary.csv).

Run with Go 1.24.4, Python 3.12 and Lean 4.19.0. All reported schedule times are model ticks on synthetic data. Native CI executed both interpreters of the schedule and compared them. It did not measure a live Go or Python scheduler's performance.

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```

The study compares four simulated workers under identical releases and service demands. It records tail response, makespan, maximum queue wait and the count of waits at or above a stated threshold.
