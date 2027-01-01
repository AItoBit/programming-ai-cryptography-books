import VersoManual
open Verso.Genre Manual
#doc (Manual) "Can a Runtime Move Tensors Before They Are Needed?" =>
%%%
authors := ["AItoBit"]
%%%

# When an idle copy engine can help

A server must run a sequence of small computations whose inputs
do not all fit in device memory. The first kernel finishes, but
the next one waits for a tensor to cross the host interface.
If the runtime could start the next copy before the first kernel
finished, it might remove part of that wait. A guess that misses
uses link bandwidth and can delay the very request we wanted to
help. This book asks how to distinguish the two outcomes.

You should know how an array is laid out, how to compile a C++
program, and how a CUDA grid breaks work into threads. You can
run the schedule replay without CUDA. The portable experiment
studies a fixed policy, a recent-reuse predictor, and three small
workloads. This draft contains simulation and offline build
evidence. Device execution and hardware results are pending.

# Establish the demand policy and resource budget

A request names one of four fixed tensors and a positive batch
count. Their widths are 4096, 8192, 16385, and 32769 unsigned
32-bit words. The last two widths exercise partial CUDA blocks.
For a fixed tensor the batch count changes compute work without
changing its copy size. This models repeated work that reads a
common tensor, rather than claiming to reproduce the inputs of
a particular deployed model.

The demand policy remembers the most recently required tensor. A
miss copies the needed tensor into the active slot and waits
before launching the consumer. A hit needs neither copy nor wait.
Keep two equally sized device buffers under both policies. Only
the speculative policy uses the second buffer for staging.
Pinned host memory holds immutable input words throughout a run.
The experiment uses explicitly managed copies. This demand policy
is an application-level analogue of demand paging, not a
measurement of CUDA Unified Memory faults.

The baseline needs a constant number of words of metadata.
The reuse policy also needs just the last three tensor IDs
and the identity of a possible pending copy. The supplied driver
holds the complete trace for reproducibility but never inspects
a future request. Retaining all output words for validation
costs space proportional to the total width over the trace.
That output allocation is constant across the two policies.

# Predict from a repeated transition

With current history A, B, A, predict that B comes next. More
generally, current must equal the ID from two positions earlier
and differ from the previous ID. Otherwise predict nothing.
This filters scans and consecutive duplicate requests.
`predictionNeverCurrent` proves that a successful prediction
names something different from the active tensor. The predictor
uses only preceding observations, including the current request.
It cannot adapt to a changed phase until that phase produces
its own recent evidence.

Submit a guess into staging after submitting current compute.
A stream holds the copy, and another holds the consumer.
Because the consumer reads active storage while the copy writes
staging storage, the operations access distinct allocations.
The program waits for the consumer before starting the next
request. At that boundary it also waits for the pending copy
before it swaps or reuses staging. On a correct guess swap the
two device pointers and use the completed tensor. On a wrong
guess keep the previous active tensor, charge the wasted bytes,
and request the correct tensor if needed. Count a final pending
copy as waste and charge its exposed tail. The finite experiment
would give an unfair advantage to the policy if it let that
copy disappear at trace termination.

The multiple-stream API can express concurrency. Concurrency
also depends on the device, pinned host memory and resources.
The two-slot invariant in `separateSlot` is a statement about
modeled identities. The source code supplies distinct
allocations and synchronization. Neither assertion alone
certifies driver behavior or proves that two timelines overlap.

# Replay the schedule in pencil

In the simulator, the copy duration is two plus the ceiling of
the width divided by 256. Compute is three plus the batch count
times the ceiling of width divided by 1024. These are dimensionless
parameters. If copy duration is L and compute duration is C, the
exposed wait is max of zero and L minus C. Of the copy, min of L
and C occurs before the boundary. This is why the two portions
sum to L, the identity verified by `splitCopy`. When L does not
exceed C, `noStallWhenCovered` proves that the modeled wait
vanishes.

Read A, B, A, B with batch one and widths 4096 and 8192.
A copies in 18 units and computes in seven. B copies in 34
units and computes in eleven. Both modes pay 18, 34, and 18 for
the first three demands. At the third request reuse predicts B,
so the last request waits 27 instead of 34. After the last
request it pays seven units to drain its unused A guess.
Both totals are 104. The speculative policy transferred one
extra A, or 16384 wasted bytes. This is a concrete example
where identifying a useful prediction does not imply a useful
policy over the whole trace.

If the fourth request is C, the wrong B still takes 27 exposed
units. C then takes 67 units to load. The delay at this
boundary is 94 instead of 67. `slowerOnMiss` proves the
general strict inequality when the wrong copy has an exposed tail.
The constants and worked arithmetic live in `exerciseWrongCopy`.

# Test the runtime before measuring it

Build the C++ replay and run the independent oracle first.
The replay maintains relative remaining time. The Python model
moves an absolute clock to each copy's completion and checks
the C++ rows, including the final drain. Both must agree for
every row. The negative checks refuse nonpositive batches,
unknown tensor IDs and empty traces. They keep malformed
requests outside the timing model.

```
bash code/check.sh
(cd lean && lake build)
```

The 384 rows vary batch count across three 64-request workloads
and two policies. The repeating trace alternates two IDs.
The shifted trace repeatedly gives the predictor a clue and
then changes the next ID. The scan provides a control with
no qualifying predictions. The simulation summaries test
that reuse helps on the repetitive trace, hurts on the shifted
trace, and is indistinguishable from demand in the scan under
this model. Treat the raw traces as reproducible inputs and
the units as analytic results, not GPU samples.

The CUDA consumer masks lanes beyond the tensor width. It
performs an integer recurrence for the requested batch count
and stores every output in an independent region. The readback
checks every word against the host recurrence outside the
measurement window. C++ unsigned arithmetic gives the same
modulo computation on both sides. A return status of 77 means
the driver probe cannot launch a kernel. The device logs
record that case separately from compiler success.

# Measure on a physical device

On a compatible host, reproduce both schedules with the same
driver and binary and run Compute Sanitizer first. Archive the
device identity, build target, driver, toolkit and whether the
device exposes asynchronous copy engines. Warm up once per
mode and workload. Alternate order in seven paired repeats.
Each run starts with a cold logical cache and immutable input
data. Capture bytes, waste, eligible hits, elapsed time, and
time the host spent waiting at copy synchronizations. Those
wait measurements include host API costs. An event timeline
from a device profiler can test whether actual transfer and
compute overlap, but profiling a production timing run may
itself perturb the results.

The primary comparison is the per-pair total time difference.
Report its median and range separately per workload. Pairing
limits simple drift, though it does not remove thermal,
clock, scheduling or PCIe effects. Report wasted bytes as an
independent quantity. A policy with only slightly lower elapsed
time and much higher transfer traffic could be a poor choice
for a system sharing that link. Consult the log before any
claims about a hardware run. This draft supplies no GPU
timings or observed device stalls.

# Exercises

## Identify the guess

For histories 0, 1, 0 and 0, 1, 2 and 2, 2, 2, predict the next
ID or explain why the control stays idle. Then locate the code
that implements the decision.

## Account for exposed work

For the four-request alternating example, compute the wait on
the fourth request and the time spent draining after its
compute. Explain why the two totals can be equal even with
a correct guess.

## Preserve the counterexample

Change the fourth request to C. Compute the resulting worst
boundary in the pencil model and explain how a log could
incorrectly report an improvement if it omitted a wait.
Then compare the shifted and scan rows in the runtime matrix.

# Solutions

For the prediction exercise, the outputs are one, absent,
and absent. In the first history the current ID repeats the
oldest and differs from the prior one. In the second the first
condition fails, and in the third the second condition fails.
`exercisePredict` checks all three results. The C++ and CUDA
programs call the same function in `model.hpp`. The scan
separately checks the no-prediction behavior in the oracle.

For the wait exercise, 34 minus seven yields 27 and 18 minus
eleven yields seven. Their sum is 34, the exact cost of the
fourth demand copy. `exerciseWarmHit` computes the three
quantities, including the seven units hidden by prior compute.
The C++ small fixture checks both totals and the wasted byte
count. The CUDA runner reports boundary waits as elapsed
host time, so the equality of modeled totals is not required
in hardware.

For C, the demand copy costs 67 and the wrong copy exposes
27 units first. The 94 units are certified by
`exerciseWrongCopy`. A row that discarded the outstanding
copy by editing its metadata would omit the 27 units during
which its stream is still busy. The implementation waits
before discarding the staging metadata. The C++ small fixture
asserts an increase for the miss. The independent oracle
compares the shifted and scan schedules against the same
policy without speculation. On CUDA, the emitted bytes and
completed output are the concrete checks for that experiment.

# A question that could change the policy

Does gating speculation by observed batch duration reduce
waste without erasing the gains on the repetitive workload?
One explanation is that large batches mostly hide wrong
copies at the expense of bandwidth. Another is that predicted
reuse is reliable only in particular workload phases. Compare
the base and gated variants across the same held-out phase
changes, with thresholds selected on separate traces. Reject
a proposed gate if its paired elapsed-time differences do not
improve while it fails to lower wasted bytes. Check the copy
timeline before claiming that the threshold improved overlap.

The model concerns one immutable tensor per request and one
copy engine model with serialized copy submissions. It omits
link sharing, variable startup latency, allocator failures,
the scheduler's decision cost and multi-tensor eviction.
`Prefetch.lean` audits the model and fixed exercises using the
kernel. The separate simulators, checked device output when
available and timing experiment answer different questions.

# References

NVIDIA, CUDA Toolkit 12.8.1, [Runtime API stream management](https://docs.nvidia.com/cuda/archive/12.8.1/cuda-runtime-api/group__CUDART__STREAM.html).
See the CUDA [Best Practices Guide](https://docs.nvidia.com/cuda/cuda-c-best-practices-guide/index.html)
for pinned memory and overlapping transfers with compute.

Bae and colleagues, [FlashNeuron](https://www.usenix.org/conference/fast21/presentation/bae),
FAST 2021, schedules activation movement with SSD storage
for large-batch training. Here the backing store is host RAM,
the trace is synthetic, and the experiment is a deliberately
smaller test of a recent-history rule.
