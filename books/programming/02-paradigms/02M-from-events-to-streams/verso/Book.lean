import VersoManual

open Verso.Genre Manual

#doc (Manual) "From Events to Streams" =>
%%%
authors := ["AItoBit"]
%%%

02M · Build the same event-time counter in Scala and Clojure. Change how records reach it, then compare every emission and the memory required to absorb a burst.

# Which time did you just count?

A customer action arrives at your service after a network pause. Its timestamp says the action happened yesterday. Should it change yesterday's report? A stream processor needs a rule about when results are final, and a rule about how much input can wait before processing. Those rules affect different observations. Changing the queue size should not silently change which events enter the report.

You will build a window counter with two delivery styles, derive its behavior on a small trace, and compare in-process queue capacity with whole-process memory measurements. You need arrays, maps, simple modular arithmetic, and either Scala or Clojure. The project preserves the same input format and state transition in each style so that the experiments vary delivery granularity deliberately.

# Chapter 1 · Define a window and close it once

This counter uses event time. A nonnegative timestamp belongs to the half-open window beginning at the previous multiple of ten and ending at the next multiple. Time nine belongs to the window ending at ten. Time ten belongs to the window ending at twenty. The end is the label in the output, so a label of twenty means the interval from ten inclusive to twenty exclusive.

A watermark says to close all windows with ends at or below its value. It is monotone, can repeat, and need not come in increments of ten. Receive a timestamp, calculate its end, and compare the end with the current watermark. If the end is already closed, increment the late-event counter. Otherwise add to the count for that window. An event may have a timestamp below the watermark and still be admissible because its window remains open. The rule concerns window ends.

A watermark emits the nonempty windows it closes in increasing end order and deletes them from the live map. End of input flushes all remaining nonempty windows. Empty windows generate no row. A timestamp domain bounded at one billion avoids overflow in the window-end arithmetic. An input with a decreasing watermark fails explicitly. Equal watermarks are allowed and cannot generate duplicate output for a previously closed window.

Practical frameworks can reopen windows or emit updates under a policy that permits late data. This project intentionally chooses final-only windows and a strict policy after closure. The two approaches answer different product questions. Choose final-only output if downstream readers require a single result per window and accept that late reports will be counted separately. Choose an updating policy only if downstream consumers can identify revisions and reconcile them.

## Lab 1 · Trace the boundary by hand

Start with an empty counter. Process events at two and seven, set a watermark at nine, process time eight, advance the watermark to ten, and finally process time nine again. Which events are accepted, and what is emitted?

Solution. The first two events create a count of two for end ten. Watermark nine closes nothing. The following event at eight still enters that window and raises its count to three. Watermark ten emits end ten with count three. The following event at nine is late. The edge trace in the data directory is the executable fixture in both languages. Lean's [`intervalBounds`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02M-from-events-to-streams/lean/WindowProof.lean#L40), [`lateAtEquality`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02M-from-events-to-streams/lean/WindowProof.lean#L44) and [`newEventCounted`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02M-from-events-to-streams/lean/WindowProof.lean#L47) establish the modeled boundary, and [`edgeOutcomes`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02M-from-events-to-streams/lean/WindowProof.lean#L81) checks the full fixture totals.

# Chapter 2 · Hold delivery order while changing delivery style

A burst has a length followed by exactly that many packets. A packet is either an event or a watermark. The push adapter reads the entire declared burst into an array of signed 64-bit words, then invokes the consumer for each stored packet in order. The pull adapter requests the next packet and consumes it immediately. The push buffer is deliberate eager batching. This is neither an asynchronous producer nor a claim about every push API. A bounded demand protocol can implement push without storing the whole burst.

Both delivery styles keep the same semantic ordering. A watermark in the middle of a burst stays in the middle. The header does not advance event time. Moving watermarks outside the stream of records would change the late-event policy, not just the interface. Empty bursts leave the counter unchanged.

The Scala implementation uses an Iterator over the source lines and an ordered map holding active windows. The Clojure implementation uses a BufferedReader, a primitive long array for eager delivery and an ordered Java map. Each language keeps the producer strategy separate from the transition. The common consumer computes the next state and writes a line only when an existing window closes.

## Lab 2 · Explain why flattening preserves the answer

Suppose a sender puts each packet in its own burst. An alternative sender buffers eight packets at a time but preserves their order. Will the final counters always agree on valid finite input? What counterexample would you use if the second sender moved watermarks behind all events in a batch?

Solution. The original delivery choices agree because both run the same transition in the same order. Folding a prefix and then a suffix equals folding their concatenation. Induct over the list of bursts to obtain the result for all partitions. [`ingestAppend`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02M-from-events-to-streams/lean/WindowProof.lean#L29) proves the two-part law and [`burstEquivalence`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02M-from-events-to-streams/lean/WindowProof.lean#L32) proves the general case. If the sender moved a watermark of ten behind an event at nine that originally followed it, a late event would become accepted. The two real runners and the independent fixture oracle exercise a watermark and a late event in the same burst.

# Chapter 3 · Retain only state that can still change

The active map has at most one entry per currently open, nonempty window. On receipt of a watermark we repeatedly emit and remove the smallest end while it falls at or below the watermark. For n packets and at most k active windows, the ordered map contributes O(n log(k+2)) work, counting each insertion, update and removal, and O(k) live entries. The output consumes one row per emitted window. Push adds O(b) space for a burst of at most b packets. Pull has no allocated array for that queue and holds the current record. Both retain reader buffers and parsing temporaries.

The Lean state models history as a function from ends to counts. A closed entry is never incremented by an event. Processing another watermark does not change counts. The invariants are that the watermark is monotone and an already closed count cannot change. Prove the one-step facts first, then use induction to show that a closed count is stable across the rest of a replay. This justifies emission once at closure in a representation that can discard the immutable entry. The proof does not verify the ordered-map library or JVM allocation. The reference harness separately compares the complete emitted rows, including emission order and drops.

## Lab 3 · Separate live state from historical state

Give two event-time scenarios where the mailbox can be small but the active map can grow. Then identify the observation that would reveal an accidental update to an already closed window.

Solution. Without watermarks, events in successively later windows accumulate one entry per distinct end, even if the consumer requests just one packet at a time. A stationary watermark has the same effect when all new timestamps fall beyond it. A window already reported must not appear again after a late event. The edge sample compares full emission streams, not merely totals. Lean's [`stepMonotone`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02M-from-events-to-streams/lean/WindowProof.lean#L51), [`closedImmutable`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02M-from-events-to-streams/lean/WindowProof.lean#L56) and [`sealedAcrossReplay`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02M-from-events-to-streams/lean/WindowProof.lean#L68) establish the model properties used to discard closed state. A production design with absent or stalled watermarks needs a separate limit on live keys.

# Chapter 4 · Measure two meanings of peak memory

The queue metric is an exact payload capacity. It counts eight bytes per allocated long slot in one live burst array. Pull allocates no such batch array. This metric excludes array headers, input buffering, parsing, maps and other runtime state. The separate process metric is peak resident memory, in KiB, reported by Linux for each isolated JVM child. It includes JVM startup, compiler activity, class metadata, garbage collection and unrelated transient buffers within that process. A peak from one metric cannot be substituted for the other.

The large burst contains 262,144 events with timestamps cycling through a thousand values. A later watermark closes ends through 500, and two more events test the closure boundary. All four variants accepted 262,145 events, counted one late event, and had a peak of 100 active windows. Push allocated 2,097,152 payload bytes for the largest burst in both languages. Pull allocated zero burst-buffer bytes in both. The exact queue property changes by construction, under a fixed primitive word representation. [`smallQueue`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/02-paradigms/02M-from-events-to-streams/lean/WindowProof.lean#L87) checks the analogous 48-byte payload result on the hand trace.

On the large fixture each language ran three fresh JVM processes per delivery strategy, alternating execution order within pairs. The Scala push RSS peak ranged from 81,636 to 92,816 KiB, while Scala pull ranged from 87,392 to 90,180 KiB. Clojure push ranged from 121,128 to 144,412 KiB, while Clojure pull ranged from 128,828 to 130,904 KiB. The ranges overlap. The measurements describe one platform and three repetitions per cell, not an estimate of tail quantiles or evidence that one style universally has lower process RSS. The queue measurement is deterministic. The process measurement depends on runtime behavior and needs larger campaigns to attribute differences.

## Lab 4 · Explain a surprising peak

One pull replay has higher process RSS than a push replay. Is that enough to show the buffer accounting is wrong? What test would distinguish a mailbox-growth model from a JVM-startup explanation?

Solution. Check the two measurements separately. A zero queue-allocation counter can coexist with a higher process peak caused by allocations outside the queue. Increase burst length while keeping timestamp distribution and the live-window count fixed. Predeclare the queue prediction of eight additional bytes per additional push slot. Measure whole-process RSS separately across paired runs with the same JVM flags, and add an independently observed allocation profile if attributing the difference is important. A flatter RSS curve than the queue prediction would undermine the claim that queue payload alone explains the process peak. The included analysis code preserves the two observations in separate columns.

# Verify the project

Run the commands in the README to compile Scala, replay Clojure and regenerate the deterministic edge, seeded and large-burst comparisons. The independent oracle verifies every output row and rejects a decreasing watermark and a truncated burst in each of the four implementations. A successful replay must terminate normally. A prefix observed before a malformed record is not an accepted complete run.

The research question is when backpressure, burst allocation or retained windows dominate memory. Fix the window geometry and clock first, then vary burst length and the watermark delay separately. Record prediction, platform, complete output and residual memory overhead. An observed change in accepted events with identical valid packet order falsifies the semantic equivalence of two concrete delivery implementations, even if each shows the same queue peak.

# Primary references

[Scala 2.13 collections and iterators](https://docs.scala-lang.org/overviews/collections-2.13/iterators.html) explains demand-driven iteration. [Clojure transducers](https://clojure.org/reference/transducers) discusses separating a transformation from its input context, a related design principle. [Apache Beam programming guide, watermarks and late data](https://beam.apache.org/documentation/programming-guide/#watermarks-and-late-data) describes broader policies. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the proof toolchain.
