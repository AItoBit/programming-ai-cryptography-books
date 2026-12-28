# Measure the kernels fairly

The tiled kernel gives each block a chance to reuse input values. We
can count the loads requested by its loops before running the program.
To find out whether that translates into a faster kernel, measure it
against a direct GPU implementation on the same inputs. Both must first
produce the same result as the CPU reference.

## Count loads before interpreting timings

The direct CUDA kernel assigns one output cell to each thread. A valid
thread loads two values per shared-axis step, so the kernel requests
2 × m × k × n input-element loads. The tiled kernel loads each valid
A element once per column of blocks and each valid B element once per
row of blocks. This gives m × k × ceil(n/T) plus k × n × ceil(m/T)
input-element loads, where T is the tile width. Invalid coordinates
produce a zero without reading global memory.

For a single full tile of width 16 with m = k = n = 16, the direct
count is 8,192 and the tiled count is 512. For (m, k, n) = (17, 19, 21),
there are two rows and two columns of output blocks. The counts are
13,566 and 1,444. These are counts from the source algorithm. Cache
hits, compiler optimizations and memory transactions determine the
actual bytes transferred. Barriers and work on padded lanes also have
a cost, so a load-count ratio gives no timing guarantee.

## Put a start and stop event around the same work

The program runs the five correctness shapes with both kernels. It
fills the output with a sentinel before each check, so a missing write
cannot inherit an earlier result. For the timing shape (513, 257, 385),
it checks both kernels again, then launches each several times and
synchronizes before gathering samples. Both use 16-by-16 blocks and the
same inputs. Allocation, copies and the CPU reference run before timing.

A CUDA event records its timestamp when the stream reaches it. The
program records a start event, enqueues twenty launches in that same
stream and records a stop event. It waits for the stop event before
reading the interval. Dividing by twenty reports an average launch
duration inside that batch, including any idle gaps in the interval.
Timing a host launch call by itself would mainly measure the work of
submitting it. The CUDA Programming Guide explains stream event timing.

Collect seven batches per kernel and alternate the order so one kernel
does not always run first. Record the device and driver and runtime
versions along with the source revision and architecture flag. Report
the median and the range for each kernel. If the range is wide, repeat
the experiment and inspect other GPU activity or clock variation.
Compute the ratio as the naive median divided by the tiled median.

## Exercises and worked solutions

### 4.1 Predict the effect of partial output tiles

Use the formulas above for (17, 19, 21) with width 16. The solution
in the Python lab uses integer ceiling division to find two blocks
along each output axis. The tiled count is twice 17 × 19 plus twice
19 × 21, which gives 1,444. The direct count is twice 17 × 19 × 21,
which gives 13,566. The test also checks an aligned case.

### 4.2 Interpret a set of batch averages

Use synthetic naive samples from 10 through 16 and tiled samples
from 5 through 11. The middle values are 13 and 8, so the ratio is
1.625. Neither value came from CUDA measurements. The Python unit test
builds the input and checks the median and endpoints. Its parser rejects
incomplete tables, duplicate sample indices and invalid durations.

### 4.3 Compare two compiled CUDA kernels

Build the program and run it first without timing to isolate errors in
the correctness checks. Then capture the timing output and pass it to
the Python analyzer. The solution in the CUDA lab checks every output
cell before recording the first event. The Python solution reports
the median ratio and both ranges. If execution fails before the CSV
header, diagnose the runtime error first. There is no sample to report.

~~~bash
nvcc -std=c++17 -O2 -arch=sm_80 code/tiled.cu -o /tmp/tiled
/tmp/tiled
/tmp/tiled --benchmark > /tmp/32u-timing.txt
python3 code/timing.py /tmp/32u-timing.txt
python3 -m unittest discover -s code -v
~~~

Use a supported architecture flag for your GPU and preserve that flag
with the raw log. This experiment compares two teaching kernels with
bounded integer inputs. It makes no claim about floating-point accuracy,
tensor-core performance or the speed of a production library.
