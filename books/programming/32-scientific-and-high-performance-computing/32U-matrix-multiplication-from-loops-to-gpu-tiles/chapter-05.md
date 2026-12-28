# Verify before publishing a result

A successful build tells you that the compiler produced a program. A
successful correctness run tells you what happened on one device for a
set of inputs. A benchmark adds a claim about performance under the
conditions recorded in the run. Keep these observations in separate
logs so another reader can tell where a result came from.

## Choose cases that exercise the boundaries

A one-by-one result with a shared dimension of one uses only one
input value from each matrix. An aligned 16-by-16 product exercises
a full block. The case with m = 17, k = 19 and n = 21 leaves a partial
tile on every axis. The 35-by-2 output has three rows of blocks and
only one column of blocks. Together these cases distinguish output
bounds, input bounds and the number of shared-axis stages. The
2-by-2 introductory product uses width two and needs two stages.

The trusted oracle computes each result cell by walking the shared
dimension directly on the CPU. The two kernels each start with a
sentinel in the output buffer. If a thread fails to store a result,
the comparison sees the sentinel even when the missing result
would have been zero. Padding must also preserve valid results.
An invalid load may affect a valid cell if its value enters a
shared tile, so checking only for a successful launch tells us
very little about the computed matrix.

## Read failures in the order they occur

A compiler diagnostic points to the toolchain setup or the source.
A runtime failure at the first allocation occurs before the program
can observe a kernel result. After a launch, the call that checks
the launch status may report an invalid configuration. The later
synchronization can report an execution error. Finally a mismatch
between a downloaded cell and the reference tells us the execution
completed but computed or stored a different value.

Compute Sanitizer can run additional checks on the correctness suite.
Memcheck reports invalid or misaligned memory accesses. Synccheck
checks use of synchronization operations. Racecheck reports hazards
in shared memory. These checks answer different questions, and none
proves correctness for all input sizes. Run them on the small cases
before benchmarking. Tool instrumentation can change timings, so the
benchmark runs separately.

## Exercises and worked solutions

### 5.1 Keep the first failing stage

Run the validation driver on a machine with the CUDA compiler but no
compatible NVIDIA driver. Predict which log first records a failing
operation. The solution compiles first, then runs the correctness
suite. If device allocation fails, its diagnostic appears in
correctness.log. The driver exits with a failure and does not invoke
the timing parser. Inspect compile.log to distinguish that outcome
from a build failure. On a configured machine, repeat the same command
in a fresh directory and compare the log sequence.

### 5.2 Check the shared-memory synchronization

Repeat the verified run under Compute Sanitizer by adding its path
with the sanitizer option. Read memcheck.log before synccheck.log and
racecheck.log. The solution uses a nonzero sanitizer exit code so a
reported error stops the pipeline. For a clean run the three logs
cover memory accesses, barrier use and shared-memory hazards.
Performance evidence comes from the separate benchmark.log.

### 5.3 Report a reproducible comparison

Use the recorded architecture and compiler version, and save the
benchmark log with the device model, driver API version, and runtime
version. The solution stores the raw samples and uses the Chapter 4
analyzer to produce summary.log. Quote the median and the range from
that summary and retain the raw log with the source revision. If any
stage fails, report that stage and omit the performance comparison.

~~~bash
python3 code/validate_gpu.py /tmp/32u-run --arch sm_80
python3 code/validate_gpu.py /tmp/32u-sanitized --arch sm_80 \
    --sanitizer compute-sanitizer
~~~

Replace the example architecture with the target for your GPU. Both
directories must be new so that a failed run cannot pick up artifacts
from an earlier attempt. Compute Sanitizer and the compiler should
come from the same toolkit. The first command needs only the compiler
and a working GPU runtime.
