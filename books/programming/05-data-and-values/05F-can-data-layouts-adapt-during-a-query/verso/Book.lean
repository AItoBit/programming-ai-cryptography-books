import VersoManual
open Verso.Genre Manual
#doc (Manual) "Can Data Layouts Adapt During a Query?" =>
%%%
authors := ["AItoBit"]
%%%

05F · Measure when a row-column conversion can repay its own cost. Verify that changing representation preserves the logical table.

# The next query inherits a physical layout

A query pipeline can change what data it touches without changing the table. A phase may scan one field across all records. The next phase may repeatedly read all fields of a small set of scattered records. Converting the layout could help the new phase, but reading and writing the whole table costs time up front. There is no gain if the phase ends before it repays that cost.

We build matched C++ and Python experiments with six integer fields per row. The narrow workload scans field zero and selects records based on a small seed-dependent predicate. The wide workload probes a deterministic sequence of positions and reads all six fields there. Narrow phases start from rows, wide phases from columns. A static plan retains the incoming layout. A switch plan converts once and performs the same queries on the target layout. Prerequisites are arrays, integer arithmetic, and the ability to read a timing table. No database planner or cache control API is assumed.

# Chapter 1 · Change physical locations without changing coordinates

The logical table has a row index i and a field index j. C++ stores it as a vector of six-element arrays or as six vectors. Python uses lists of tuples for rows and tuples of columns. The Python representation shares Python integer objects rather than creating packed C++ fields. Treat its timings as a valid separate interpreter experiment, not as the same memory traffic.

For each position and field, both conversions must preserve the value originally found there. The implementation transforms the entire table, including the fields the narrow workload does not use. This is intentional. The next phase may query any field, so a projection that discards columns would be a different operation. An empty input produces an empty table with six empty columns and returns a zero checksum.

The Lean model defines a row as a key and a list of payload values. Transposing a row list creates two columns, one for keys and the other for payloads. Zipping them returns the original sequence. [`roundTrip`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05F-can-data-layouts-adapt-during-a-query/lean/Adaptive.lean#L11) proves the result by induction. The head pair returns unchanged, and the tails are paired in their original order by the induction hypothesis. [`conversionPreserves`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05F-can-data-layouts-adapt-during-a-query/lean/Adaptive.lean#L31) then establishes that a conversion between the two modeled layout alternatives leaves the observed row list unchanged. This proof is independent of how long the copy takes. The six-field host implementation is checked by full round trips and by query checksums.

## Lab 1 · Keep coordinates separate from storage order

Consider the rows containing key 3 with payload 4 and 5, and key 9 with payload 2. Write the logical columns and reconstruct both rows. What would reversing the payload column change?

Solution. The key column is 3 and 9, while the payload column contains the lists 4 and 5, then 2. Zipping aligned elements gives back both original rows. Reversing payloads would move the value 2 to key 3, even though the multiset of payloads would be unchanged. Lean's [`preserveExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05F-can-data-layouts-adapt-during-a-query/lean/Adaptive.lean#L53) computes the unchanged observation for the original pair. The runtime checks are sensitive to coordinates because each query is independently computed from the deterministic coordinate generator.

# Chapter 2 · Derive the switch threshold

Suppose the current representation costs s time units per query and the destination costs f, with s equal to f plus a positive saving d. A conversion costs C. A phase of h queries pays h times s if it stays, and C plus h times f if it switches. Under the constant-cost assumptions, switching is strictly profitable exactly when C is less than h times d. The first profitable positive horizon for positive d is one plus the integer quotient of C by d. Equal total cost is a tie. The implemented selector stays on a tie and stays if estimated saving is zero or negative.

The Lean theorem threshold proves the inequality by distributing multiplication and cancelling the common h times f term. [`benefitMonotone`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05F-can-data-layouts-adapt-during-a-query/lean/Adaptive.lean#L44) proves that a profitable horizon stays profitable at a larger horizon under the same constants. [`noSaving`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05F-can-data-layouts-adapt-during-a-query/lean/Adaptive.lean#L48) handles the case of equal per-query times with a nonnegative conversion cost. These facts support the decision rule, not the assumption that a real cache-sensitive phase has constant per-query cost.

## Lab 2 · Count future queries needed for a conversion

A conversion costs 30 units. Each future query costs ten on the incoming layout and five after the switch. How many queries pay back the conversion, and how many make a strict profit?

Solution. At six queries the two costs are both 60, so the conversion exactly pays back the cost. At seven, switching costs 65 while retaining costs 70. The policy first switches at seven. C++ performs the test with integer division to avoid overflowing the product of a long horizon and a saving. Python uses exact integer multiplication. The harness checks the boundary policies in both languages and executes chosen plans on the Python fixture. The Lean theorem [`measuredPlanExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05F-can-data-layouts-adapt-during-a-query/lean/Adaptive.lean#L51) checks the tie and the first strict improvement in this example.

# Chapter 3 · Measure entire phases as well as conversion

The benchmark constructs both initial layouts before timing. It measures bare conversion separately, with retained output checked against the independently built reference. For an end-to-end phase the switch plan starts the clock before conversion and stops after the queries and destruction of the temporary layout in C++. The static plan times the same seeded queries without conversion. Results are folded into checksums that are compared within each pair and against the independent coordinate oracle. The standalone measured conversion includes destination allocation and excludes destruction, and should not be subtracted directly from a phase time as if the measurements were additive.

Nine pairs alternate the execution order. Each pair tests horizons of one, four, sixteen and 64 queries. The published results include zero-size boundary measurements, 4,096-row experiments in C++ and Python, and a 262,144-row C++ experiment. They contain 810 observations in total. The reported paired differences are switch time minus static time. The raw samples retain the checksum, physical plan, seed, horizon and interval. Test timings ran on a shared x86-64 environment, so individual runtimes can be affected by load, page allocation and cache population.

For 262,144 rows in C++, the narrow phase did not repay conversion at the median at any tested horizon. Its median switch penalty was approximately 1.105 ms at one query and 0.442 ms at 64. The wide phase did repay the cost at the median at 64 queries on this run, with a median improvement of about 2.520 ms. The smaller tested horizons of one, four and sixteen did not show a median improvement. The observed range for the wide 64-query paired difference was approximately minus 3.813 through plus 0.762 ms, so the improvement was not universal across the sample. The data bound a tested crossover to the range after sixteen through 64 for that median comparison. They cannot identify the exact smallest profitable horizon or guarantee monotonicity of physical timings.

## Lab 3 · Read the measured crossover correctly

Does the tested 64-query wide result mean every phase of 64 wide queries should switch? Can you certify that the 17-query phase would win?

Solution. The positive upper end of the paired difference range is direct evidence that switching could take longer even at 64. The experiment did not time 17 queries. To resolve the intermediate horizons, predeclare a denser grid, verify the same checksums and run more independent blocks. [`benefitMonotone`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05F-can-data-layouts-adapt-during-a-query/lean/Adaptive.lean#L44) tells you what would follow if conversion overhead and per-query savings were constant, which the measurements do not prove.

## Lab 4 · Predict a layout failure and catch it before timing

Alter the conversion so the last field uses the next row's position. Which workload is most likely to miss the defect, and which correctness check catches it?

Solution. The narrow query ignores every field except field zero and could produce the same answer under the defect. A wide query that touches a shifted coordinate may detect it, but checksums can cancel. The full equality check on round-trip conversion directly catches the shifted field even when a reduced query result is unchanged. The mathematical [`conversionPreserves`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/05-data-and-values/05F-can-data-layouts-adapt-during-a-query/lean/Adaptive.lean#L31) theorem applies to the correct definition of conversion, not to a substituted program with an incorrect field source.

# Complexity and a falsifiable extension

For N records with W fields, conversion performs O(NW) visits to coordinates and uses O(NW) destination slots while the source remains retained. A narrow scan performs O(N) accesses. Wide probes use O(PW) work for P visited positions. A smaller field working set can affect effective bandwidth and latency, while the source and destination coexist during the conversion. A useful predictor needs both query forecasts and memory constraints. These programs time two controlled candidate plans without making such forecasts from a production trace.

A follow-up can ask whether one fixed cost estimate predicts the first profitable horizon across phase changes. Train that estimate using a declared independent sample, then compare preset horizons on a held-out test trace. Keep data, processor, compiler and clock fixed, record both chosen and counterfactual plans, and retain rounds in which the predicted advantage has the wrong sign. A single stable wrong-sign case refutes a universal prediction. Direct cache and allocation measurements would be needed to support a claim about the cause of a misprediction.

# Primary references

[Abadi, Madden and Hachem, Column-Stores vs. Row-Stores, SIGMOD 2008](https://doi.org/10.1145/1376616.1376712) studies implementation differences behind storage-layout comparisons. [C++ steady clock](https://eel.is/c++draft/time.clock.steady) and [Python perf_counter_ns](https://docs.python.org/3.12/library/time.html#time.perf_counter_ns) describe the clocks used here. [Lean 4.19.0 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents data types and proof facilities.

