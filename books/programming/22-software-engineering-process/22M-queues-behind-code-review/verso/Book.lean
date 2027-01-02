import VersoManual
open Verso.Genre Manual

#doc (Manual) "Queues Behind Code Review" =>
%%%
authors := ["AItoBit"]
%%%

# Two reviewers and one arrival stream

Suppose you submit a small change to a module whose usual reviewer already has several changes in flight. The reviewer understands the code and could finish your change quickly once work starts. The other reviewer is free but will need more time to understand the module. Which policy gives you an answer sooner? A stopwatch around a single review has no way to settle the question. You need to account for the work in front of the change and for the work that your assignment leaves for the other person.

This book builds a discrete-event simulator for that trade-off. Two assignment policies see identical arrivals. Rotation distributes assignments in input order. Expertise sends each change to its topic specialist. The study measures when review begins, when it ends, and how much of the work each reviewer handles. You will implement the event ledger in Python, use SQLite to recover the same counts from the ledger, and use R to analyze differences between paired runs. The Lean library proves the arithmetic of the schedule and supplies executable solution examples.

You should know basic Python lists and loops, SQL grouping, and the idea of a sample mean. The R code uses base R. You will also need basic shell commands and the pinned Lean compiler if you want to check the proof library. No repository history, individual reviewer data, or credentials enter the experiment.

# The time model

A review request supplies a unique identifier, an arrival minute, a topic, and two positive durations. There are two topics and two reviewers. Reviewer zero specializes in topic zero, and reviewer one specializes in topic one. Each request carries a specialist duration and a generalist duration. The specialist duration can equal the generalist duration. Zero service time is excluded so multiple instantaneous completions need no special convention. Times are integers. A topic match selects the specialist duration without drawing any additional random value.

Arrival order is stable. When two requests arrive in the same minute, the request listed first makes its assignment first. A reviewer handles one job at a time, in assignment order, with no interruptions. A job assigned to a free reviewer starts at its arrival. For a busy reviewer, the job starts immediately after the last scheduled completion. An arrival exactly at the scheduled completion can start that minute. This convention implies half-open service intervals, with a start included and a finish excluded.

The event loop maintains two next-free times, initially zero. For a selected reviewer, the new start is the maximum of arrival and next-free time. The finish is start plus service time. The difference between start and arrival is waiting time. Replace only that reviewer's next-free time with the finish. Each update schedules one service completion. You can process the arrival events in file order because the policy chooses a reviewer from the arrival index or the topic, while all future effects of scheduled jobs are recorded in the next-free times.

An explicit priority queue can represent completions and arrivals at once. Here the compressed representation gives the same start and finish times for a fixed ordered input. Take an induction on the number of processed arrivals. Initially both reviewers are free. Assume each next-free time equals the end of its assigned intervals. The new job goes after those intervals or after an idle gap, whichever occurs later. The update retains that invariant for the selected reviewer. The other reviewer keeps the same intervals. This argument needs nonpreemptive service, stable assignments, and a work-conserving reviewer. A policy that cancels work or reacts to reviewer interruptions needs additional events.

# A hand trace

Write three requests in order. The first arrives at minute zero with topic zero. The second also arrives at minute zero with topic zero. The third arrives at minute one with topic one. Give all three requests specialist duration four and generalist duration nine.

Expertise sends the first two jobs to reviewer zero. They start at zero and four and finish at four and eight. Reviewer one starts the third job at minute one and finishes at five. The waits are zero, four, and zero minutes. Rotation sends the jobs to reviewers zero, one, and zero in that order. Reviewer one starts the second request at zero and finishes at nine. Reviewer zero starts the third at minute four and finishes at thirteen. The waits are zero, zero, and three. The mean wait is lower under rotation on these three jobs. The mean turnaround is lower under expertise because the two generalist jobs each add five service minutes. Write down which measure you promised to optimize before making a policy choice.

On a list with an even number of requests, rotation gives the same count to both reviewers. With an odd number, reviewer zero gets one extra. The count alone gives no guarantee about workload. In this trace, rotation assigns two jobs to reviewer zero, with thirteen busy minutes, and one job to reviewer one, with nine. Under expertise the counts are also two and one, with eight and four busy minutes. A team concerned with equitable effort should inspect both busy minutes and counts. Observed effort in a real review process may also include reading, coordination, and context switching outside scheduled service.

# Contracts and complexity

For every emitted record, the start is at least the arrival and at least the selected reviewer's previous finish. Consequently the wait is nonnegative and the recorded service intervals are disjoint on each reviewer. Finish minus start equals service. The total time from arrival to finish equals wait plus service. The code checks these conditions in a pass over the event ledger. It checks assigned reviewers and durations against the input as well. Duplicate identifiers, unsorted arrival minutes, invalid topics, and invalid durations receive errors. An empty stream emits no records. The statistical analysis requires complete groups and refuses a dataset without the planned replicates.

For an ordered stream of n valid requests, choosing the reviewer and updating two times takes constant work per decision. The simulator uses linear time and one identifier set of size at most n for validation. With a distinctness guarantee on the input, the two times and the arrival index suffice for scheduling state. The experiment driver saves both ledger rows and inputs. The constrained SQLite import uses a primary-key index to detect a duplicate within a scenario, seed, and policy. With n ledger rows it pays index insertion costs as well as the work of computing the aggregates. Without a suitable order, grouping may also require a temporary sort. Run the SQLite query planner on the SELECT when comparing physical plans and record the SQLite version because plan details can change.

In the [Lean source](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/lean/ReviewQueue.lean), `start_after_arrival` and `start_after_previous_finish` prove the bounds for all natural times. They follow from the two lower bounds of a maximum. `service_duration` proves the service identity for natural numbers. For `flow_balance`, first use the arrival bound to justify subtraction, then add the service to both sides of the start identity. `rotation_valid` bounds the residue by two and `expertise_valid` checks the two possible topics. The former uses the positivity of the modulus, while the latter needs only the Boolean definition.

The Python loop follows this transition and tests its trace. The Lean theorems apply to the natural-number model. Python validation, SQLite execution, pseudo-random sampling, and PDF or HTML generation are checked by their respective tools. The source correspondence is reviewed against the equations; it has no machine-checked translation proof.

# Design a paired simulation

Use thirty seeds per scenario. Each generates ninety-six requests. In the balanced scenario, independent topics have equal probabilities and interarrival gaps are integers from three through seven minutes. The skew scenario keeps those gaps and routes eighty-six percent of the topic draws toward topic zero in expectation. In the burst scenario, clusters of twelve arrivals are separated by an additional thirty-three minutes, and within-cluster gaps range from zero through three minutes. Specialist durations are uniform over the integers three through eight. Add an independent duration from four through nine minutes to get the generalist duration. The CSV files record realized draws so the comparisons can be repeated when the random generator's behavior changes between versions.

Each pair is the two policy outputs on one generated sequence. Save the potential durations and topic before executing either policy. If one policy drew longer service times by chance than the other, the resulting mean might say more about the random generator than reviewer assignment. A paired analysis removes that source of accidental imbalance from this experiment. Pairs retain between-seed variability. Jobs within a seed are related because a single long review can delay subsequent jobs, so a bootstrap over individual jobs would discard the queue dependence.

For each seed, calculate mean expertise wait minus mean rotation wait using the exact wait sums and the number served. Average the thirty paired changes. For an uncertainty summary, resample thirty paired differences with replacement, take their mean, and repeat four thousand times. Use the type-seven quantile for the 2.5th and 97.5th percentiles. This is a descriptive percentile bootstrap over the simulated workloads. Thirty seeds and four thousand resamples leave Monte Carlo error, and coverage can be poor for skewed or multimodal totals. Pooled ninety-percentile waits describe the ledger for that scenario. They do not estimate the interval of a quantile difference. The chosen workload parameters remain fixed in the resampling, so the interval says nothing about inaccurate topic frequencies or missing sources of service time.

# Reproduce the experiment

From the volume directory run `bash code/check.sh`. It prints the installed Python, SQLite, and R versions, runs the queue tests, writes the data, invokes the SQL query, checks its output against the Python oracle, and runs the paired R analysis. Read the [runtime log](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/evidence/runtime.log) for the versions and observed output of this edition.

The [Python simulator](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/code/simulate.py) writes potential inputs and realized events. The [SQL query](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/code/summary.sql) imports the ledger into a constrained table and emits reviews, wait totals, per-reviewer counts, and per-reviewer busy times. The [R analysis](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/code/paired.R) joins seeds within scenarios and calculates paired intervals and descriptive quantiles. The [event ledger](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/data/events.csv), [potential inputs](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/data/arrivals.csv), [seed summaries](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/data/summary.csv), and [paired analysis](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/data/paired.csv) contain the data needed to check every result. The shell script is a supplementary entry point. The PDF fiche specifies Python, SQL, and R.

To run the components separately, use `python3 code/simulate.py data` in the volume directory. Then execute `sqlite3 < code/summary.sql > data/summary.csv` and `Rscript --vanilla code/paired.R data/summary.csv`. From the Lean directory, `lake build` checks the proof library and prints the axiom audit. From the Verso directory, `lake build manual` compiles the book with the pinned dependencies.

# Results and investigation

balanced: mean wait 4.18 minutes on rotation and 1.17 on expertise. The paired change was -3.00 minutes with a 95 percent percentile interval from -3.59 to -2.44. The pooled 90th percentiles were 12.00 and 4.00 minutes, respectively. The mean absolute review-count gaps were 0.0 and 7.7, the busy-minute gaps were 28.0 and 44.4.

burst: mean wait 28.65 minutes on rotation and 8.67 on expertise. The paired change was -19.97 minutes with a 95 percent percentile interval from -22.31 to -17.76. The pooled 90th percentiles were 54.00 and 20.00 minutes, respectively. The mean absolute review-count gaps were 0.0 and 7.9, the busy-minute gaps were 32.8 and 46.8.

skew: mean wait 14.30 minutes on rotation and 5.54 on expertise. The paired change was -8.75 minutes with a 95 percent percentile interval from -10.84 to -6.81. The pooled 90th percentiles were 46.00 and 15.00 minutes, respectively. The mean absolute review-count gaps were 0.0 and 67.8, the busy-minute gaps were 220.6 and 371.8.

On these three designs expertise lowers both the mean and the upper-tail waiting time. Its mean gap in busy minutes is wider in all three, especially under skew. Even with an expected topic-zero share of eighty-six percent, the shorter specialist duration offsets the concentration of requests under the chosen arrival rates. The skew case refutes a rule that expertise must raise upper-tail waits whenever one topic is dominant. The hand trace supplies a smaller counterexample to a universal preference for expertise.

The mechanisms underlying these runs differ. Specialization can reduce service demand without spreading topic-zero arrivals to the second reviewer. Rotation balances counts by construction, while a generalist can take longer on the same request. A burst can create a short-lived backlog even when the next idle gap lets all work clear. Read each row against the arrival pattern and the two service distributions. Differences in mean wait and in the upper tail can point in different directions. The count gap and busy-minute gap likewise answer separate questions.

A falsifiable follow-up is that increasing the topic-zero share while holding arrival and service draws fixed eventually widens expertise's upper-tail waits relative to rotation. Choose a grid of topic thresholds before examining the results, preserve common random numbers across thresholds, and report the first threshold where the 90th percentile difference exceeds a practical margin such as two minutes. The hypothesis is rejected on that grid if the margin is never crossed. A second follow-up is to reduce the generalist penalty until rotation improves waiting time in the clustered workload. Report the whole curve, including thresholds where a ranking changes or is ambiguous. The experiment here supplies data for the three specified scenarios. The two follow-up grids are proposed extensions.

Do not infer moment-by-moment staffing needs from a long-run identity. Little's queueing result connects long-run average occupancy, throughput, and time in system under its assumptions. A finite batch with a startup and a drain period needs a consistent observation horizon. As a simple audit, integrate the number waiting from the first arrival to the last start. With every request observed to start and no jobs waiting at the initial boundary, the area equals the sum of its waits. Cutting the observation window at an arbitrary minute truncates intervals still open at that boundary.

# Worked exercises

## Exercises to attempt

Exercise one. Apply the tie convention. Compute the three waits, the reviewer counts, and the busy-minute sums.

Exercise two. Audit the idle boundary. A topic-one specialist is free at minute nineteen, when a two-minute job arrives. Write the event row.

Exercise three. Reconcile counts and time. Consider four arrivals numbered zero through three, with arrivals at the minute matching their number. Let their topics alternate starting at zero, with two-minute specialist service and seven-minute generalist service. Compare both policies, then explain why a count balance alone cannot establish a busy-time balance.

The full solutions are executed by the [Python exercise driver](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/code/lab_cases.py), the [SQLite exercise checks](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/code/lab_cases.sql), and the [R exercise checks](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/code/lab_cases.R). The shared exercise ledger is generated in the lab. Attempt the calculations before reading the next three sections.

## Solution to the tie exercise

 Under expertise the waits are zero, four, and zero. Under rotation they are zero, zero, and three. In each policy the counts are two and one, because the topics happen to have the same counts as the alternating assignment on this trace. The result follows by updating one finish at a time. Sorting equal arrivals by their identifiers could change which request starts first if the stored order differs. The [Python tests](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22M-queues-behind-code-review/code/test_simulate.py) assert the wait vectors and recheck each ledger relation. The Lean theorem `hand_example` evaluates the two ready-time lists with those arrivals. The SQL aggregate computes the corresponding wait totals from event rows, and the R analysis consumes the exact totals without rounding the seed means.

## Solution to the idle exercise

A job arrives at minute nineteen and its assigned reviewer is initially free. Its specialist duration is two. The start is nineteen, the finish is twenty-one, and the wait is zero. The idle gap before minute nineteen cannot be counted as the job's wait because the job has not arrived. The Python test asserts the complete event. In Lean, `wait_zero_if_ready` proves the general case assuming ready is at most arrival. The equality case uses the same premise. `wait_exact_if_busy` supplies the complementary identity when arrival is at most ready. The SQL table checks the resulting row equations, and the R script checks that all groups contain the prescribed number of observed requests.

## Solution to the count exercise

The alternating stream assigns reviewers zero, one, zero, and one in both policies. Its starts are zero through three, its finishes are two through five, and each reviewer has four busy minutes. The Lean theorem `alternating_trace` verifies both traces. In the tie exercise the same counts accompany total busy times of twelve and twenty-two minutes, as confirmed by both SQL and R. `full_hand_trace` and `full_idle_trace` prove the concrete traces using the recursive model. `schedule_conserves` proves that every natural-time input request yields one modeled ledger row by induction on the input list. Count one review for each new assignment. The sum of counts increases by one, regardless of reviewer, which is `load_conserved` in Lean. The theorem `rotation_pair` proves the even and odd assignments for a consecutive pair starting at an even position. Busy-minute sums count service durations, which change when a policy sends jobs across topics. In code, compare the SQLite counts and busy totals with the Python oracle and inspect the busy-gap columns of the R output. Name the quantity you are looking at before deciding whether a policy balances work. For an empty input, the wait list is empty by `empty_waits`, and a sample mean requires an explicit nonempty cohort.

# References

Bacchelli, A. and Bird, C. (2013), Expectations, Outcomes, and Challenges of Modern Code Review. Sections IV–V study motivations and the challenge of understanding changes. The study supports treating familiarity as relevant and describes knowledge transfer that our queue has no state for. [Microsoft Research publication](https://www.microsoft.com/en-us/research/publication/expectations-outcomes-and-challenges-of-modern-code-review/).

Little, J. D. C. (1961), A Proof for the Queuing Formula, Operations Research 9(3), 383–387. [Journal DOI](https://doi.org/10.1287/opre.9.3.383).

Python 3.12 documentation, [Priority queue implementation notes](https://docs.python.org/3.12/library/heapq.html). A calendar with completion and arrival events can use a sequence number to break ties explicitly.

SQLite, [Built-in aggregate functions](https://sqlite.org/lang_aggfunc.html). The observed implementation version appears in the runtime log.

R stats manual, [Sample quantiles and type-seven interpolation](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/quantile.html). The computation records the installed R version, fixes the seed and sampling method, and uses four thousand resamples for each scenario.
