import VersoManual
open Verso.Genre Manual
#doc (Manual) "Threads, Queues and a Working Pipeline" =>
%%%
authors := ["AItoBit"]
%%%

# The file appears twice on purpose

A photograph appears twice in an import list. Perhaps two
album entries refer to the same path. Another image has a
damaged header. A sequential import can label both occurrences
and record a failure for the damaged image without disturbing
anything else. Once workers finish out of order, it is tempting
to collect results in a map keyed by filename. The duplicate
then silently disappears. This chapter shows why backpressure
and identity belong to the same design conversation.

You will build a Go and a Python pipeline that reads image
metadata. The prerequisites are lists, records, file reading
and small command-line programs. You will use a worker queue,
an output queue and a collector. The formal model describes
identity preservation given an exact permutation of jobs.
The native lab probes when that premise holds.

# Define one result per manifest row

A manifest has one nonempty path per line. Give each occurrence
an ordinal, starting at zero, before putting it in a queue.
For each occurrence return the input path, detected format,
width, height and status. The supported fixture formats are
PNG and JPEG. Classify a missing file separately from a
malformed header and an ordinary file-open error. Record zero
dimensions and no format when metadata could not be read.
Failure to read one file is an output row, not an excuse to
skip the occurrence.

The output is CSV in manifest order. This format is useful
because tests can compare entire records with an independently
generated table. Path strings with commas exercise escaping.
A repeated filename is legal. An empty manifest produces
only the header, and an empty row is rejected. Both adapters
work on the laboratory's UTF-8 text manifests, ordinary files
and fixture dimensions. Metadata inspection does not decode
all image pixels and cannot establish that the scan data of
a reported image is valid.

# Pass work without dropping responsibility

The input producer owns sequence numbers. Its loop submits one
job for each input row and cannot submit an ordinal twice.
Each worker owns a job from retrieval until it submits one row.
That row transfers responsibility to the collector, which checks
that the ordinal is in bounds and has not been seen before.
When all workers have finished, compare the number of distinct
results with the number submitted. This catches missing rows.
Only then write the CSV, retrieving row i from slot i.

There are two resource bounds. The input queue has capacity
twice the worker count. The workers can hold at most one input
each. Thus at most three times the worker count of jobs are
running or in the input queue. The theorem
`inputBacklogBound` proves the arithmetic from those two
premises. A producer may hold a local next item while blocking.
The result queue also has its own bounded capacity. The
manifest and ordered output still take space proportional to
the input size. A bounded channel by itself does not make a
program use constant memory.

The collector must receive while the producer can be blocked
and workers may be blocked on output. Running a producer to
completion before collecting could deadlock with two bounded
queues. Start workers and producer independently, and keep
the collector draining rows while either is active. A result
checker that returned on the first invalid ordinal would starve
blocked workers. The implementation records a defect and drains
the pipeline before reporting it.

# Two ways to signal completion

Go uses channels. The producer closes the input once every job
is submitted. The workers range over that channel until it is
drained. A wait group counts worker departures and a single
coordinator closes the result channel after they have all
departed. No workers close it independently. Closing a result
stream before a worker has sent its final row is an error.

Python uses synchronized queues and sends one sentinel for
each worker. Sentinels follow all real work and carry no ordinal.
The result stream gets one stop marker per worker, after that
worker's final result or internal exception. The collector
waits for all such markers, then joins the threads. Unexpected
worker exceptions are carried to the collector as errors
rather than leaving a worker silent. A local failed image
decode goes down the ordinary tagged result path. This protocol
separates the end of a queue from a failed file.

A path usually costs one open and a header parse. For the
laboratory's supported decoders, total parsing work depends on
the amount of header data examined. Pipeline coordination adds
a constant number of enqueue and dequeue operations per item.
Reassembly uses indexed lookups, avoiding an unnecessary global
sort. Parallelism can hide blocking or improve throughput in
some conditions, but varying worker counts here is a safety
test, not enough to infer speedup. Storage caching, the Go
scheduler and Python's allocation and thread behavior vary.

# Connect the protocol and the proof

The Lean function `label` retains the ordinal and pairs it
with an abstract inspection outcome. Induct on the list of
jobs. The empty case emits no keys. The first job in a
nonempty list contributes exactly its own key, and the
induction hypothesis preserves the keys in the tail.
`outputKeys` states this identity. If the worker order is
a permutation of the input jobs, `keyPermutation` says the
keys are permuted in the same way. `uniqueIdentities` says
that distinct input keys remain distinct. These are
statements about an assumed permutation and a total labeling
function. They do not prove that native workers reach a send
under every scheduler or that image libraries agree on malformed
reports. Collector checks and fixture evidence address the
executable correspondence in the selected environment.

# Run the laboratory

```
bash code/check.sh
(cd lean && lake build)
```

The corpus has 56 generated images, four repeated paths, two
invalid inputs and two missing files. Its oracle uses the
declared dimensions and the plan for failures. It does not
reuse either metadata worker. The laboratory checks four
worker counts in each language, namely one, two, four and
eight. Each run compares all 64 rows, including data values,
errors and order. Both commands check an empty corpus and fail
on out-of-range worker counts and an empty manifest record.
A separately compiled Go race build repeats the eight-worker
test. That race detector observes one actual execution and
cannot exclude every race in a different schedule.

Try changing the work order by grouping large-looking headers
and missing files, or moving duplicate paths far apart.
An independently checkable research question is whether
increasing the worker count reduces median wall time before
the shared storage path saturates. Randomize process order,
use many fresh processes and record cache state. Reject a
putative speedup if it disappears when ordering and cache
conditions are paired. Identity remains a prerequisite for
interpreting any such timing study.

# Exercises and solutions

## Keep both copies

Add the same path at two positions and predict the result. For
the sample with positions zero and one, the metadata agrees but
the ordinals remain distinct. A missing path at position two
returns its own row with a missing status. The native corpus
checks duplicate paths and missing entries and the Lean
`exerciseDuplicate` lemma records the abstract outputs. Examine
the collector's duplicate-ID check to see why a duplicate path
and duplicate ID require different treatment.

## Empty input is a valid job

Run both native commands against an empty manifest. Output is
the CSV header only. Go's producer closes without submitting
a job. Python's producer submits one sentinel per worker.
Neither protocol requires a worker to find a real job before
finishing. `exerciseEmpty` proves the absence of abstract
results for the empty list. The fixture checks the live protocol
with eight workers and ensures they all terminate.

## Bound a two-worker backlog

Configure two workers. At most two jobs can be held by workers
and four can be waiting in the input queue. The bound is six
jobs after admission and before result handoff, as recorded by
`exerciseTwoWorkers`. Place the result collector after a
blocking producer, and reason what happens when workers can
no longer send. The buffer buys time but cannot resolve the
circular wait. Both working implementations keep the collector
active during admission.

# Primary references

[Go 1.24.4 image decoding](https://pkg.go.dev/image@go1.24.4#DecodeConfig)
defines the header-level operation. The
[Go WaitGroup documentation](https://pkg.go.dev/sync@go1.24.4#WaitGroup)
describes the closing coordinator's synchronization primitive.
The [Python 3.12 synchronized queue](https://docs.python.org/3.12/library/queue.html)
documents bounded capacity and blocking operations.
The [Pillow 13 Image module](https://pillow.readthedocs.io/en/stable/reference/Image.html)
describes opening and identifying images.
The [W3C PNG third edition](https://www.w3.org/TR/2025/REC-png-3-20250624/)
defines image dimensions in the header.
