import VersoManual
open Verso.Genre Manual

#doc (Manual) "Measuring the Lifetime of a Byte" =>
%%%
authors := ["AItoBit"]
%%%

# The cache is full. Why is the process getting larger?

Suppose a search service keeps the last four mebibytes of compressed
responses. The cache stops growing after a few hundred requests, but the
resident set continues to move and some cache updates take noticeably
longer. A migration from Java to Go or Rust changes the allocator, the
runtime and the code that the compiler emits. The conditions under which
an application drops a value are easier to compare than the process
numbers each runtime happens to report.

In this book you will implement one reproducible cache in three
languages, check every workload against an independent FIFO oracle,
and compare process residency and tail service time. The same tests
exercise the three real binaries. Lean proves the claims about logical
retention and bounded addresses. The laboratory then asks where
logical accounting stops predicting observable behavior.

You should be comfortable with an array, a modular index, a Linux
command line and reading percentile summaries. You can do the
arithmetic exercises without Linux. The measured laboratory uses
Linux procfs, a child process that you own, and permission to sample
its resident set. It needs no privileged profiler or GPU.

# Define the byte whose lifetime you will measure

Let capacity be the number of slots and width the number of bytes in a
payload. A put at step t allocates a payload, fills it with the byte
t modulo 251, and places it at slot t modulo capacity. The old slot
value is dropped at publication. All payload bytes are observed in
the final checksum. The choice of 251 keeps the values within one
byte and avoids a zero checksum except for short traces. A partially
filled ring contains empty slots.

Use half-open intervals for admission history. After N puts, a value
belongs to the cache exactly when its step is in the interval from
max of zero and N minus capacity up to, but excluding, N. Each such
value is the newest representative of its residue class among the
steps already seen. To see why, two steps use the same slot exactly
when their difference is a multiple of capacity. Their distance is
strictly less than capacity inside the final interval. Every earlier
step has a later representative in that interval. This establishes
the FIFO interpretation without simulating the ring.

The executable oracle computes the interval start with subtraction.
It multiplies the number of retained entries by width and sums their
synthetic payload values. It never imports a language implementation or
indexes a ring. In Lean, `liveWindow` assumes an index below the total and
characterizes a survivor. `slotBound` assumes positive capacity and
`sameSlotNextCycle` demonstrates the repeated slot location.
`retainedBound` bounds the count and `admissionDelta` proves the
one-entry increase before the cache is full. After warm-up,
`logicalBytesAfterWarmup` proves the closed form when the total is
at least the capacity.

The common logical count includes payload bytes only. It excludes
an empty slot, object headers, pointer arrays, allocator metadata and
any retained buffer owned by the runtime. An old payload can remain
in a heap after it stops being reachable. Conversely, an allocator
can reuse a page without immediately returning it to the operating
system. Neither fact changes how many payload bytes the cache holds.

# Carry the model through each implementation

Java stores byte arrays in an array of references. The warm-up and
timed loops both allocate a fresh array, fill it with `Arrays.fill`,
and replace a ring reference. A reachable ring retains its current
payloads. G1 later decides when to reclaim unreachable arrays. The
checksum reads Java bytes as unsigned values because the byte type
is signed and values above 127 are part of the data.

Go uses a slice of byte slices. Each put creates a fresh backing
array, fills it, and writes the slice into its position. The previous
slice leaves the ring. The tracing runtime can keep memory committed
afterward. The timing loop uses the monotonic component of Go's time
values through `time.Since`. It reads collector counters on either
side of the loop and emits the retained pause history for that
counter range.

Rust uses a vector of byte vectors. Assigning a fresh vector to a
slot drops the vector previously owned by that slot. Its buffer can
be reused by the underlying allocator. The timed region includes that
drop, which differs from how the tracing runtimes release storage.
The code uses safe Rust and the standard allocator for the Linux
target. The comparison does not require a custom allocator, ad hoc
pool or explicit garbage collection.

One put touches width bytes and changes one reference or owning
handle. It takes time proportional to width in the abstract model,
with constant-time slot selection. A complete scan takes time
proportional to live bytes plus the slot count. Retained payload is
bounded by capacity times width. The timed storage is a separate
array of fixed size equal to the number of measured operations. It
affects residency. A fixed upper bound on logical payload does not
give a bound on time spent in an allocator call or in the scheduler.

# Instrument a common measurement point

The first number is the logical payload count from walking the cache.
The second is resident memory from the operating system. The third is
the duration of each cache put. These observations answer different
questions and need different sampling rules.

The driver launches each binary on the same logical CPU and feeds
the same dimensions. It waits for the child's readiness line after
the final scan. It reads `Rss` from the child's `smaps_rollup` while
the child waits to read a newline from standard input. Each child
keeps the ring live across that gate. Java uses a reachability fence,
Go uses `runtime.KeepAlive`, and Rust keeps the ring in scope and
passes a reference to `black_box` after the gate. Each process emits
its timing samples only after the gate is released, keeping per-put
I/O outside the window. This midpoint between computation and
process exit makes residency comparable at a specified phase.

RSS includes resident portions of stacks, program code, runtime
structures and any resident file-backed mappings. Read a value of
8192 KiB as the observed resident footprint of the whole process
at that instant. Converting KiB to bytes is arithmetic. Calling the
difference from live payload allocator waste is an inference this
measurement cannot support. Shared resident pages and the runtime
baseline are among the reasons for the gap.

Service time is elapsed wall-clock time from before allocation
through publication and the Rust drop. A scheduled interruption
can show up in these samples. The Java log reports G1 pause events
whose uptime decoration lies in the measured interval at
millisecond granularity. Very short windows can put events close
to the edge. The Go history reports the pause summary per
completed collection cycle counted in the two snapshots. It is
a different runtime metric with a bounded history. The driver
refuses to call that history complete if the reported count exceeds
what survived in the ring. Rust has no event stream for a tracing
collector in this experiment. Its service samples remain measured.

# Run two cases with the same payload capacity

Use the source directory as your working location. Java 21 and its
compiler, Go, Rust, Python and Linux taskset must be on the path.
The recorded build used Temurin 21.0.7+6, Go 1.24.4 and Rust 1.87.0.
The driver captures native tool versions, glibc, platform and hardware.

```
bash code/check.sh
(cd lean && lake build)
```

Use 128 slots of 32768 bytes for the wide profile and 256 slots of
16384 bytes for the narrow profile. Both run 768 untimed warm-up puts
and 1024 timed puts. The number of live logical bytes is 4194304
at the gate in both configurations. The checksum is 641171456 for
wide and 516669440 for narrow. The difference is expected because
the smaller allocations retain a longer suffix of the trace. Since
the number of puts stays fixed, the narrow case transfers fewer
payload bytes per timed window. Both effects must be considered when
interpreting time.

Each profile uses three fresh processes per runtime. Rotate first
position across repetitions to spread a simple order effect. The
service-time data comprise 18432 intervals grouped into 18 process
runs. Use the nearest rank convention, the observation at the
ceiling of p times the sample count in the sorted sample, using
one-based indexing. Ties are observations. Do not collapse all
samples across processes before looking at each process's
percentiles. Neighboring puts share allocator and collector state and
are not independent draws. With three process replicates, report
the range of observed process percentiles and keep the individual
runs available.

The measured ranges are packaged in `data/RESULTS.md`. Read them
alongside `data/summary.csv`, in which order, CPU, workload dimensions,
payload count, checksum, RSS, sample count and service percentiles
share one row per process. Inspect individual puts in
`data/operations.csv` and runtime-specific events in
`data/gc-events.csv`. Check `evidence/runtime.log` before using the
numbers in a comparison on another machine.

# Read a surprising result without hiding uncertainty

If a runtime has a lower p99 at the same RSS, the measured workload
on that runner exhibited a smaller service tail. The result alone
does not attribute the difference to byte copying, collection or
release. Compare the three repeats, note the elapsed timings and
look at the two profiles separately. A repeat with a transient
host interruption can alter the tail without representing a stable
runtime property.

The CPU affinity limits which logical CPU runs the processes. It
does not give exclusive access to its core, fix frequency, or
quiet workloads elsewhere on the machine. Java runs with one
active processor, a fixed lower and upper heap size and G1. Go uses
one logical processor and an explicit collection target. Neither
configuration equalizes the number of runtime helper threads or
the amount of memory reserved. Versions, all arguments, the worker
position and the runtime name are part of the evidence.

A testable follow-up varies the allocation width at fixed logical
payload capacity and repeats the complete process experiment in
randomized order with separate calibration for each runtime.
One hypothesis is that holding capacity constant while increasing
width raises the number of timed samples beyond a fixed service
threshold. Reject it if the preregistered direction disappears in
independent process repeats on the specified machine. Another
changes only the Java maximum heap or Go collection target.
Record RSS again at aligned observation points before attributing
a shift to heap policy. Neither question requires replacing the
common oracle or treating a GC event as a cache put.

# Exercises with solutions

## Count bytes before capacity

Run seven slots of width three from an empty start with zero
warm-up and two timed puts. Predict the number of resident
logical payload bytes and the oracle checksum. Then change the
capacity to zero and explain the expected outcome.

The live steps are zero and one. The count is six, and three
copies of zero plus three copies of one yield three. The Rust,
Go and Java runs use these dimensions, and the independent
driver verifies both outputs. A zero-slot ring cannot define
slot selection, so the three launchers reject it before reporting
measurements. Use `exercisePartial` for the closed arithmetic
and the native loop in `measure.py` for the negative test.

## Locate the surviving value after wraparound

Use one slot, width seven, two warm-up puts and three measured
puts. Predict the value of the fill byte at the gate. Identify
whether a write should allocate and drop even if the target
slot never changes.

Step four is the last operation and the slot is always zero.
Seven copies of four give checksum 28 and seven live bytes.
Every put still allocates a new payload. The previous value
leaves the cache on each replacement after the first. This is
a logical publication rule across all runtimes and a synchronous
drop in the Rust implementation. Run the native small cases and
check `exerciseWrap` and `sameSlotNextCycle` in the proof library.

## Compare equal live bytes with unequal allocation width

Run both measurement profiles. Select a runtime and compare its
minimum and maximum per-process p99. Explain why the profiles
still measure different kinds of put and why equal live bytes
cannot establish equal RSS.

`exerciseEqualFootprint` proves equality of logical bytes after 1792
puts. Divide the total payload capacity by slot count to recover
each width. The wide case copies twice as many bytes per put.
The checksum and oracle provide an independent guard against
mixing the histories. The complete solution in `code/measure.py`
generates both raw distributions and a table of per-process ranges.
To answer the RSS part, use the whole-process range in KiB and
identify the process sections outside the payload. There is no
theorem that process occupancy equals the live payload formula.

# Evidence, assumptions and bibliography

The Lean namespace is `ByteLifetime`. Its equations cover natural
indices, the closed logical byte accounting and the three
exercise fixtures. The `lake build` log records the dependency
audit of each declaration. A theorem about the abstract ring
does not prove that Java, Go or Rust implements it. The common
oracle and native boundary tests supply bounded evidence of
that correspondence. RSS, service times and collector pauses
are empirical observations with separate runtime assumptions.

Consult the Go 1.24.4 documentation for `runtime.MemStats` and
`PauseNs` at [pkg.go.dev](https://pkg.go.dev/runtime@go1.24.4#MemStats).
Use the Java 21 release documentation for
[ManagementFactory](https://docs.oracle.com/en/java/javase/21/docs/api/java.management/java/lang/management/ManagementFactory.html)
and the [Java 21 launcher reference](https://docs.oracle.com/en/java/javase/21/docs/specs/man/java.html)
for GC unified logging. The [Rust 1.87 allocator API](https://doc.rust-lang.org/1.87.0/std/alloc/struct.System.html)
documents the operating system allocation interface.
The [Linux kernel procfs documentation](https://www.kernel.org/doc/html/latest/filesystems/proc.html)
describes `smaps_rollup` and its process-level aggregation.
