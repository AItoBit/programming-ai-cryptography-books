import VersoManual
open Verso.Genre Manual

#doc (Manual) "Multi-Project Studies That Replicate" =>
%%%
authors := ["AItoBit"]
%%%

# A clock choice changes a comparison

A pull request opens on Friday evening and receives a review on Monday evening. Its calendar delay is three days. The same pair of timestamps contains only one day of weekday time under a UTC calendar. Another request might receive a review after one full weekday and a few additional hours. On calendar time it appears faster than the weekend case. On weekday time the ranking can reverse. A study that silently changes the clock while moving between projects can produce an apparent disagreement even if the underlying measurements match.

This study repeats one analysis on three public GitHub repositories. We recover an interval from PR creation to the first qualifying submitted review, keep a record of every excluded identifier, and measure the same interval on two clocks. Git locates project provenance and fingerprints the inputs. SQLite expands intervals into day fragments and calculates durations. R independently reconstructs the durations and compares results within projects. Lean checks the time model and the boundary examples. You will need a shell, Git, SQLite, and base R. Refreshing the public ledger requires access to the GitHub API and the supplementary Python acquisition script.

# Fix the sampling frame and the review endpoint

We use twelve consecutive GitHub numbers per repository. The windows are 4100 through 4111 for Lean 4, 12400 through 12411 for Ruff, and 124850 through 124861 for CPython. The numbers were fixed before calculating any delays. These are small, reproducible classroom cohorts. They do not cover a common calendar window or represent a random sample of any project's review work. The versioned [cohort manifest](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22P-multi-project-studies-that-replicate/code/cohorts.csv) drives the collector and the coverage audit. A GitHub number may identify an issue rather than a pull request. Every number in the manifest has one disposition.

The starting timestamp is the PR's public creation time. The end is the minimum submitted review timestamp on or after creation, on or before the fixed UTC cutoff of December 31, 2026 at 23:59:59, and with a qualifying reviewer. The reviewer must have GitHub account type User and a distinct ID from the PR author. Accepted review states are APPROVED, CHANGES REQUESTED, COMMENTED, and DISMISSED. The last state counts a past review submission whose outcome was later dismissed. Account type User is a proxy for human participation. An automated account registered as a User may remain in the cohort. The metadata provides a timestamp for a review submission event. A PR discussion comment, invitation, or draft review does not establish that endpoint.

We do not assume that current draft status records when the PR became ready for review. Creation is a stable start with an obvious interpretation and includes time the author may have spent in draft. First submission is an operational proxy for first reviewer response, and it can miss earlier contact in comments or in another channel. If the reader's question is response after marking ready, the required input is a reliable readiness timeline. When comparing methods, select and document the start and end definitions independently of the resulting ranking.

A missing public PR, a creation after the cutoff, a missing author, or an absence of a qualifying review receives a separate disposition. HTTP authorization, rate, connectivity or server errors stop the collection rather than becoming observations. API pagination is checked until the final page. An excessive pagination depth aborts the run. For the analysis of observed intervals, PRs without a review are omitted and appear in the exclusion table. A missing review has no fixed duration. A larger study should preserve right-censoring at a known time and consider survival methods if its target includes pending reviews.

# Define the clocks and invariants

Use nonnegative integer Unix seconds. A UTC day is 86,400 seconds in this representation. The integer quotient of a timestamp by 86,400 is its day index. The epoch started on a Thursday, so adding four to the index and taking a remainder modulo seven maps Sunday to zero. Business days in the laboratory are residues one through five. All hours of those days count. The model has no working-hour windows, holidays, local reviewer timezone, or adjustments for daylight saving. Unix timestamps also follow the Unix convention for leap seconds.

The calendar duration is the difference between the end and start. For weekday duration, split the half-open interval at UTC midnights. On each day, choose the later of opening and day start, and the earlier of review and next day start. Subtract the bounds when the intersection is nonempty. Add only fragments on Monday through Friday. An endpoint at midnight creates no fragment of positive length for the next day. A zero-length interval gives zero on both clocks. Negative intervals are rejected. Using half-open intervals avoids counting any second twice at adjacent day boundaries.

Prove the elapsed identity by noting that the first fragment begins at opening, the last ends at the review, and the right endpoint of each interior fragment equals the left endpoint of its neighbor. The interior endpoints cancel when summing differences. Replacing some nonnegative fragment lengths by zero can only decrease the sum. In the [Lean code](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22P-multi-project-studies-that-replicate/lean/Calendar.lean), `overlap_le_elapsed` uses the two bounding min and max inequalities for any single day. `weekday_le_total` inducts on a list of day-length pairs, preserving the inequality when a weekday length is kept and when a weekend length becomes zero. Together with the partition identity in this chapter, this explains why weekday duration cannot exceed calendar duration. Lean compiles the list inequality and the concrete evaluations. The all-interval telescoping argument is in prose, and the runtime compares the implementations on each published interval.

# Read the two implementations

SQLite imports the paired timestamps into a strict table with a unique project and PR-number key. A recursive common table expression walks each interval in UTC day steps. Its cursor initially equals the PR creation time. Each iteration advances to the smaller of the review time and the next midnight. The advance is positive unless the interval has reached its endpoint. A zero-length seed row still emits a duration of zero. The grouping query sums only eligible fragments and returns one row per PR.

R constructs each inclusive sequence of touched day indices and intersects the interval directly with weekday days. A stop precisely at midnight can put that next day into the sequence, where its intersection is zero. Checking both paths catches boundary errors such as using a ceiling for the start, counting Saturday as a weekday, losing same-second observations, or using local clock conversions. Complexity is proportional to the number of day fragments. A daily walk is appropriate for this collection. For millions of intervals, count complete weeks arithmetically, treat the endpoint fragments separately, and test the revised code against this reference.

# Run from the frozen ledger

From the volume directory run `bash code/check.sh`. It confirms Git blob IDs for the saved inputs, tests the SQL against the hand-computed boundary cases, checks that the SQL rejects an inverted interval, and runs the independent R calculation on every released interval. The [Git provenance script](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22P-multi-project-studies-that-replicate/code/provenance.sh) saved the three public HEAD references and the Git blob identities of the analysis inputs. These refs report the repo states visible at collection. The API review timestamps remain mutable independently of ordinary Git history, so a checkout at a saved ref cannot reproduce their historical visibility. The [frozen input](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22P-multi-project-studies-that-replicate/data/delays.csv) is the reproducible basis of the numerical results.

For a fresh snapshot, set up authorized access to GitHub's public REST API and run `bash code/check.sh --collect`. The optional bearer token is supplied through the environment. It stays out of artifacts. The Git lookup and API calls are required only for refreshing or collecting new windows. Continue with a new data revision if upstream availability, permissions, or review records change. The source tree includes the [collector](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22P-multi-project-studies-that-replicate/code/collect.py), [SQL](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22P-multi-project-studies-that-replicate/code/durations.sql), [R](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22P-multi-project-studies-that-replicate/code/analyze.R), [row dispositions](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22P-multi-project-studies-that-replicate/data/disposition.csv), [exclusion counts](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22P-multi-project-studies-that-replicate/data/exclusions.csv), and [runtime evidence](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22P-multi-project-studies-that-replicate/evidence/runtime.log). Retained rows have project and PR number plus the two public timestamps in seconds. Reviewer IDs are used in memory only to exclude author reviews. The data omits identities, comments, diffs, and other personal text.

Report the median delay on each clock and the paired median amount of time removed. Those are different operations. The median of the paired changes need not equal the difference between the two medians. Resample complete PR-level paired differences within each project to get a descriptive percentile interval for the median time removed. The code uses 2,500 resamples and type-seven percentiles. PRs sharing reviewers or release events can be dependent, and these cohorts are very small. The intervals indicate sensitivity to the retained cases, with no population coverage guarantee. Treat repeated project ordering as a finding about these windows and report case counts alongside any rank changes.

# Results of the replication

astral-sh/ruff: analyzed 7 intervals and excluded 5. The median calendar delay was 4.41 hours, and the median weekday delay was 4.41 hours. Weekend removal changed 2 intervals. The median paired time removed was 0.00 hours (bootstrap percentile interval 0.00 to 48.00 hours).

leanprover/lean4: analyzed 1 intervals and excluded 11. The median calendar delay was 0.43 hours, and the median weekday delay was 0.43 hours. Weekend removal changed 0 intervals. The median paired time removed was 0.00 hours (bootstrap percentile interval 0.00 to 0.00 hours).

python/cpython: analyzed 3 intervals and excluded 9. The median calendar delay was 1.28 hours, and the median weekday delay was 1.28 hours. Weekend removal changed 0 intervals. The median paired time removed was 0.00 hours (bootstrap percentile interval 0.00 to 0.00 hours).

This snapshot contains only eleven observed intervals across the thirty-six identifiers. Two Ruff intervals lost weekend time, and the order of project medians did not change. Lean contributes one observed interval. Its zero-width resampling interval repeats the sole observed outcome, so it cannot establish that weekends have no effect in that project. CPython likewise has only three intervals. Treat this run as a protocol replication and a test of the two-clock comparison. These counts cannot support a ranking of the organizations' ordinary review speeds.

Compare the affected counts with the excluded counts. An estimate formed from only a few PRs can move substantially when one previously unavailable review enters the ledger. The two durations for an included PR use the same start and stop, so their difference isolates the calendar rule for that record. Cross-project differences still mix policies, assignment, urgency, draft use, team location, and unobserved differences in what people count as a review. The registered exclusion reasons indicate which observations are missing. They do not establish whether times for omitted PRs would have been larger or smaller.

Rigby and Bird report first responses and full review intervals across multiple software projects in their 2013 case study. This volume reproduces the cross-project question using a declared public cohort and a first submitted GitHub review. The endpoint, calendar windows, collaboration systems, and samples differ from those of the original case study. Compare the protocol before comparing the magnitudes. A falsifiable follow-up is that the median ordering across repositories remains the same under both clocks when applying the same endpoint to a scheduled six-week window. Predeclare the dates, censoring method, and minimum retained counts. One ordering reversal under those conditions falsifies that robustness claim. An independently informative follow-up would use human first comments as the endpoint and report how often the two endpoints disagree on the first recorded response.

# Exercises and solutions

## Attempt a hand audit

Exercise one. An interval runs from Friday 18:00 to Monday 18:00 UTC. Compute the elapsed duration, the weekday duration, and the time removed, then describe how a weekend-heavy project could move in a comparison.

Exercise two. A PR opens and is reviewed in the same second. A second PR is submitted and reviewed within Saturday. Classify both under the two clocks and explain why weekday duration alone cannot identify an instantaneous review.

Exercise three. Verify that the fragments between Monday 23:00 and Tuesday 04:00 count every second once. Explain which data validation should reject an inverted timestamp and how to preserve a checksum for the original fixture.

## Solution to the weekend case

Calendar time is seventy-two hours. The included fragments are Friday eighteen to midnight, six hours, and Monday midnight to eighteen, eighteen hours. The fragments add to twenty-four hours. Weekend removal subtracts forty-eight hours. A similar PR with twenty-five calendar hours all on weekdays would be faster on the calendar clock and slower on the weekday clock. The SQLite fixture expects 259,200 calendar seconds and 86,400 weekday seconds. R matches that fixture and Lean's `weekend_example` checks the arithmetic and day selection.

## Solution to the zero case

The same-second interval has zero on both clocks. The Saturday-only fixture has 50,400 elapsed seconds and zero weekday seconds because each intersected day fragment is ineligible. `zero_example` and `inside_weekend_example` check the weekday results. The fixture covers that distinction in SQLite and R. Use calendar duration when analyzing whether a submission was instantaneous.

## Solution to the weekday crossing

The segments have one hour before midnight and four afterward. Both are weekday fragments, for 18,000 seconds on each clock. Lean proves the weekday calculation in `weekday_crossing_example`. A reversed interval violates the ingest constraint before aggregation. For exact fixture provenance, use `git hash-object --no-filters code/fixtures.csv`; the byte identity changes if the newline convention or any measurement field changes. When matching analytic values, keep provenance hashes with the program outputs and retain the original ordered input.

# References

Rigby, P. C. and Bird, C. (2013), Convergent Contemporary Software Peer Review Practices. Proceedings of ESEC/FSE, Section 4 and Figure 1. [Author copy](https://users.encs.concordia.ca/~pcr/paper/Rigby2013FSE.pdf).

GitHub REST API, version 2022-11-28. [Pull request reviews and submitted timestamps](https://docs.github.com/en/rest/pulls/reviews). The public repository state is observed through Git. [Git remote references](https://git-scm.com/docs/git-ls-remote).

SQLite, [Recursive common table expressions](https://sqlite.org/lang_with.html). The [base R quantile definition](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/quantile.html) specifies the interpolation used in the percentile summaries. The installed versions appear in the runtime record.
