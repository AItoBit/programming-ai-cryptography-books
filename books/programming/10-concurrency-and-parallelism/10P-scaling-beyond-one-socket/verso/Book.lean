import VersoManual
open Verso.Genre Manual
#doc (Manual) "Scaling Beyond One Socket" =>
%%%
authors := ["AItoBit"]
%%%

# More cores can move the bottleneck

Imagine a batch in which one socket owns most of the tasks,
while another has idle cores. A thief can move useful work to
the idle cores, but the data belonging to a stolen task may
still reside close to its original owner. The observed runtime
mixes the gain from balancing work with the cost of changing
memory locality. A speedup curve alone cannot distinguish them.

This draft builds a controlled synthetic experiment in C++,
OpenMP and base R. It supplies real measurements from the
available runner and an explicit protocol for a two-socket
campaign. The cross-socket experiment remains pending. You
should know OpenMP teams, thread affinity, integer arithmetic,
and elementary distributions. The mathematical companion
quantifies slot transfer and work accounting rather than
claiming a model of system timing.

# Fix the scheduler and its workload

Each run starts with 96 independent tasks already assigned to
worker queues. Every task repeatedly reads immutable integers
in the region associated with its original owner. A task has
an identity, a home worker and an iteration weight. Keep input
locations and weights fixed across a static and a stealing run
for the same team and layout. This permits a serial, deterministic
checksum of all read values. The weight is the exact number of
read iterations, not an elapsed-time estimate.

The static worker removes tasks from the back of its own queue.
The stealing worker tries the same operation first. When its own
queue is empty, it visits the other queues in a fixed cyclic
order and tries to remove a task from the front of a victim.
Two removals on one queue are serialized by that queue's mutex.
A worker owns the removed task until it records completion.
Because no new tasks are admitted, a probe of all empty queues
can retire. Workers already holding tasks finish before the
parallel region ends. This is a finite, fixed batch. A
dynamic spawning implementation needs its own termination rule.

The balanced input maps consecutive task identities round-robin
to home workers. The skewed input assigns 72 tasks to worker
zero and distributes the rest among other workers, when there
are other workers. Each worker has the same read-loop code.
The placement alternatives use OpenMP core places with close
and spread binding, and log each worker's observed CPU and
place. A virtual CPU number is evidence of execution location
as presented to the process. It is not independent evidence of
physical socket topology.

# Record locality and work separately

Each worker first touches a region of uninitialized integer
storage after entering the bound OpenMP team. Depending on
the host's memory policy and cpuset, eligible pages may go to
a local node. The benchmark records the placement of worker
threads. It does not query physical residency of every page.
A stolen task still reads its home worker's region. Thus
the count of stolen work is a software observation. It cannot
supply remote-memory traffic or page residence on its own.

Use elapsed wall time from the team start barrier through
the batch completion barrier. Exclude initial memory writes,
serial references, process startup and printing. Include
waits, lock operations, task execution and the final barrier.
Record per-thread tasks, stolen tasks, iterations, CPU and
place, program duration and checksum. For a run define work
imbalance as maximum worker iterations divided by their mean.
This measure isolates one kind of load. A worker that gets
the same iteration count may take longer because of locality
or contention.

For a fixed worker count, total loop work is proportional to
the sum of job weights. A failed steal probes other queues
in bounded order. In the worst case a worker scans the
whole team whenever it runs out of local tasks, adding
work and taking locks. The storage is proportional to
the number of jobs plus the per-worker memory regions.
The data include CPU placement and queue discipline, but
thread bindings alone cannot rule out siblings sharing a
physical core, caches or host-level noise.

# Explain the accounting invariant

Moving a task removes one entry from the donor and adds one
to the receiver, or transfers it directly to that receiver's
active slot. When the donor is empty, a theft changes
neither count. Lean's `workConserved` makes the arithmetic
explicit. `nonemptyDonorDrops` states the premise under
which the donor loses an item, and `emptyNoTask` handles
the failure branch. Repeating this reasoning across serialized
pops preserves the count of queued, active and completed
work until the batch finishes. The model does not encode
OpenMP locks or certify the compiled implementation.
The C++ laboratory independently checks one completion per
task identity and a deterministic sequential checksum.

# Read the observed scaling curves

```
bash code/check.sh
(cd lean && lake build)
```

The R program validates 72 actual measurements from the runner:
two placement policies, three team sizes, two layouts, two
schedulers and three repeats. It pairs the checksums of
static and stealing modes at fixed placement, team, layout,
and repeat. The per-worker rows sum to the total iteration
budget. The scaling curve is each policy's median elapsed
time with one worker divided by its median elapsed time
at the given team size, within the same layout and
placement setting. The table gives the minimum, median,
maximum, median stolen count and median work imbalance.

Use the raw CSV to compare work assignment with elapsed
time. Better work balance can coincide with longer runtime
if the queues contend or the memory regions become less
cache-friendly. Treat all timing ranges as within-run facts.
Three repetitions share the infrastructure and cannot
support a precise confidence interval across systems. The
plot shows what the runtime reported for the current CPU
set, not a measured transition between two physical sockets.

# Design the missing experiment

Use an authorized Linux machine with two visible physical CPU
sockets and NUMA nodes. Start with equal-size core teams on
one socket and on two sockets, excluding sibling threads or
documenting their use. Collect the effective binding for
each worker. Control first-touch initialization and use a
verified NUMA policy. Confirm page residence through an
independent host facility, such as an authorized page-location
query and process NUMA maps. Preserve the physical host and
CPU mapping alongside the samples.

One explanation for a slowdown is unequal work assignment.
It predicts a higher iteration imbalance even with most
memory placed near executing workers. Another is remote
residence after stealing. It predicts a locality change with
the same weight distribution. A paired study can hold the
task assignment fixed while moving only memory placement, and
then hold memory placement fixed while changing the home
distribution. Randomize run order across fresh runs. If a
claimed locality penalty persists when page residence and
core sets are matched, test code-generation, lock-contention
and frequency explanations before attributing it to NUMA.
Current artifacts do not substitute for that campaign.

# Exercises and solutions

## Move one task without creating work

With 72 jobs at the donor and eight at the receiver, a
successful transfer leaves 71 and nine. Their sum remains 80.
`exerciseSkew` checks this simple case. In native execution,
the receiver owns the task immediately after the queue pop;
its completion is counted once under its unique identity.
The exact-once check distinguishes a task move from duplication.

## Identify an empty victim

An empty victim yields no task and cannot reduce its count
below zero. `emptyNoTask` certifies the case. The C++ pop
checks emptiness while holding the queue lock. A failed full
probe is sufficient for this fixed batch because no thread
can publish more queued work later. That conclusion does
not transfer to a pool with producers still running.

## Distinguish skew from memory residence

At four workers, the skew layout puts 72 tasks on the first
worker and eight on each other. `exerciseAllAssigned`
checks that all 96 are admitted. The R summary reports
iterations, not just task counts, so varying job weights
remain visible. Compare static with stealing at fixed
placement and quote the actual work ratio. Explain why seeing
a stolen count above zero is insufficient to report remote
memory traffic. The worker may be on the same node, and a
page can have a placement different from the intended
first-touch policy.

# Primary references

The [OpenMP affinity specification](https://www.openmp.org/spec-html/5.1/openmpsu41.html)
defines binding and places. The [Linux NUMA memory policy documentation](https://www.kernel.org/doc/html/latest/admin-guide/mm/numa_memory_policy.html)
distinguishes memory policy from administrative CPU and node
restrictions. Blumofe and Leiserson,
[Scheduling Multithreaded Computations by Work Stealing](https://doi.org/10.1145/324133.324234),
JACM 46(5), 1999, analyzes randomized scheduling under
structural assumptions. The current benchmark uses locked
deques, fixed victims and a non-spawning finite batch, so its
measurements do not verify that scheduler's theorem.
