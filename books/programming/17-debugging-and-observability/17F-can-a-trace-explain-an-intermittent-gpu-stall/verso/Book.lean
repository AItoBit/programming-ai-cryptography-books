import VersoManual
open Verso.Genre Manual

#doc (Manual) "Can a Trace Explain an Intermittent GPU Stall?" =>
%%%
authors := ["AItoBit"]
%%%

# Draft and measurement question

A host thread often takes longer to submit a second GPU operation than a first one. A synchronization call between submissions is an obvious suspect. A second possibility is that the first kernel actually takes longer on those iterations, leaving the host blocked for a reason that would persist on the device. A trace should distinguish work, time between operations, and time before the next host submission. This draft supplies the paired experiment and validates the analysis with deliberately synthetic events. CUDA execution and measured conclusions require an authorized device.

You need CUDA streams and events, simple intervals, and the ability to run Python and C++17. The CUDA collector launches two calculations in one stream. The first sometimes receives a larger amount of deliberately configured work. In the fence variant the host waits for its first completion event before submitting the second operation. In the stream variant it omits that wait. Both still wait after the second completion so the output can be checked. Each subsequent pair reverses order relative to the previous pair. Initial pairs are warm-up. Output checks are part of the experiment and failing outputs invalidate its performance observations.

# Know what the clocks describe

A CUDA event recorded into a stream marks progress past earlier work in that stream. The elapsed time between two events estimates a device interval. A host monotonic clock marks when the CPU starts submitting work or finishes waiting. These clocks have different origins. Adding an event offset to an arbitrary host timestamp would make an apparently precise timeline without an alignment model.

Place an origin event into an empty stream and read the host clock just before recording the event. Synchronize on it, then read the host clock again. Under the model in which units agree locally, the actual origin lies somewhere in that bracket. Every later relative event time translates to an interval of possible host times by adding that offset to both endpoints. The bracket includes host calls and synchronization latency, so it can be wide. The interval does not account for clock drift across long observations or the finite resolution of event timing. Report it as an uncertainty contribution. Test short sections and retain the raw anchors.

The collector records device events just before and after each launch. This estimates a bracket around the work in each stream section and can include submission gaps. An event marker is not a hardware instruction counter. A narrower study of kernel start and completion could use device tracing facilities that expose kernel activities and timestamp correlation. The comparison in this book deliberately operates at the event-bracket level.

# Inspect a pair before analyzing many

Take the first row in the synthetic fixture. The origin bracket is 100 through 108 microseconds. The first section ends at device offset 31. Its aligned interval is therefore 131 through 139. The second section starts at offset 55, so the device gap is 24. In the paired stream-only row, the end stays at 31 and the next start is 36. The gap is five and the reduction is 19. The first work bracket does not change. The second pair's reduction is seven. These are intentionally constructed data rather than evidence that the CUDA result will follow either pattern.

The host-wait hypothesis predicts an effect of removing the middle fence. If delay is largely between the first section and the next submission, the device gap and host interval may shrink, while first-section duration remains comparable. The longer-kernel hypothesis predicts that removing the middle wait may allow earlier submission, but the first section still takes longer and a same-stream second launch cannot overtake it. A possible outcome is a smaller device gap combined with unchanged end-to-end time, if another cost dominates. Record enough quantities to make these competing outcomes visible.

The Python analyzer requires complete pairs and ordered host and device coordinates. It measures the gap on the device coordinate system so that clock-origin uncertainty cancels from that subtraction. It also stores alignment windows and the difference in first-bracket duration. Medians on the two synthetic pairs illustrate the calculation only. For measured data, compare by trial and preserve variation by workload group. Report medians and the spread across independent process runs. Do not count every event in one process as an independent device trial.

# Prove the local algebra

In `lean/Alignment.lean`, `shifted_bounds` assumes the true origin is inside its host bracket. Adding the same nonnegative amount to all three values preserves both inequalities. `equal_width` shows that this translation does not reduce the uncertainty width. The hypothesis about clock calibration lives outside the arithmetic theorem. `gap_adds` decomposes a monotone device interval into two adjacent nonnegative pieces. Each proof is over exact natural-number coordinates, not floating-point CUDA timestamps.

A validation tool must reject reversed event order under the one-stream model. Otherwise truncation, an invalid pair or inappropriate subtraction could report a zero gap and conceal an error. The exercise declarations compute the exact fixture windows, both reductions and a rejected reversed order. The C++ test and Python analysis check the same examples. CUDA correspondence requires the collector and timing APIs to run on a device. An offline compile verifies syntax and code generation without testing those assumptions about device behavior.

The analysis reads n trace rows and groups by trial. Its comparisons take linear work before sorting trial keys, and sorting and median calculation can take n logarithmic work. Memory is linear in retained rows. A streaming variant could enforce paired adjacency and retain per-pair summaries. Any such optimization should preserve the raw input files for audit.

# Exercises and worked solutions

**Align an endpoint.** Using the first pair, compute the possible host time of the first device end. The solution is the interval 131 through 139, obtained by adding 31 to both endpoints. The C++ and Python tests assert that interval. Lean declaration `example_window` verifies the implication from the anchor bounds.

**Distinguish work from spacing.** Explain what changing the fence does to the synthetic gap without changing the first work bracket. The first device gap changes from 24 to five and the second from 12 to five. The reductions are 19 and seven. Both solutions are computed in Python and `fixture_reduction` checks the arithmetic. Running the CUDA collector on an authorized device would replace these stipulated coordinates with observations.

**Reject a bad comparison.** Consider a first section ending at 56 followed by a second section starting at 55. Under the one-stream event model that ordering is invalid. The C++ gap routine and Python analyzer reject reversed inputs. Lean declaration `reversed_rejection` gives the exact failed comparison.

# Define the publication gate

On an authorized NVIDIA device, record its model, driver, CUDA version, architecture, host and sample ordering. Build the collector for that architecture, execute whole paired runs and save every raw trace. Require the exact result checks before comparing timings. If the first work duration moves systematically with the treatment, that result weakens a pure host-wait explanation. If the gap stays unchanged despite removal of the wait, it refutes the proposed effect on that workload. Future runs can add activity collection to distinguish idle gaps from event placement effects.

The existing synthetic CSV, native test log and offline compilation log establish reproducibility of the analysis components. They leave the measured question open. The [CUDA event API](https://docs.nvidia.com/cuda/cuda-runtime-api/group__CUDART__EVENT.html) documents event recording, synchronization and elapsed time. NVIDIA's [asynchronous execution guide](https://docs.nvidia.com/cuda/cuda-programming-guide/02-basics/asynchronous-execution.html) explains host and stream ordering.
