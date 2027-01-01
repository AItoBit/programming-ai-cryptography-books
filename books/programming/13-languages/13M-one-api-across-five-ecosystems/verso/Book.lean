import VersoManual
open Verso.Genre Manual

#doc (Manual) "One API Across Five Ecosystems" =>
%%%
authors := ["AItoBit"]
%%%

# One invitation, two possible instants

A meeting notification says half past one in New York on an autumn Sunday. That clock label occurs twice when the local offset changes. An API that sends only the label leaves the client without enough information to recover the instant. Our laboratory supplies an unambiguous UTC instant and an IANA zone identifier. Five clients convert the record, exercise a real HTTP lifecycle, and agree on outcomes while retaining their native diagnostics. You need a basic understanding of UTC, HTTP status and exceptions or result values. The loopback server and fixture records are included.

The protocol serves one UTF-8 line containing a UTC ISO timestamp, a tab and a zone name. Its successful response is a local hour and minute, followed by a tab and a signed number of minutes from UTC. The protocol is a narrow teaching API. RFC 5545 motivates making the zone and ambiguity policy explicit. A full calendaring parser would additionally have to handle recurrence, local-time ambiguity, event durations and embedded timezone definitions.

# Keep the instant when displaying a time

At 05:30 UTC on 3 November 2024, New York displays 01:30 and offset minus 240 minutes. At 06:30 UTC it displays 01:30 and minus 300. In each case subtracting the offset from the local reading recovers the original minute with the date retained. Forgetting the offset in an attendance log conflates the two records. For a spring example, compare 06:59 and 07:01 UTC on 10 March 2024. The elapsed duration is two minutes. The wall clock jumps from 01:59 to 03:01.

Start with offset arithmetic before invoking a time-zone library. The Lean definition `localMinute` works on an unwrapped integer minute axis, using a supplied offset. `offset_roundtrip` proves cancellation of that offset by addition and subtraction. `repeated_hour` and `skipped_hour` evaluate the two New York examples. `quarter_hour` tests the Kathmandu offset. The arithmetic does not derive historical offsets or validate timezone databases. The fixture offsets are checked by Python zoneinfo and separately by five runtime implementations.

Kotlin uses Java's ZonedDateTime. Swift uses Foundation for the zone's offset and civil formatter. C# converts a DateTimeOffset through TimeZoneInfo. Dart uses the pinned timezone package because its core DateTime alone cannot select every named zone. TypeScript uses the platform's Intl formatter in Node and extracts the offset from structured parts. Their data sources can differ by platform and release. Record those versions when a result matters for future dates. The same instant may acquire a different future label after a governmental rule change.

# Distinguish transport, server status, decoding and cancellation

A successful HTTP exchange can carry a malformed domain record. An HTTP 404 shows that the server was reachable and gave a response. Cancellation means the client ended its wait. It does not tell you whether remote work completed. These distinctions drive the public contract: malformed calendar data returns 65, a non-200 HTTP status returns 69, transport failure typically returns 74 and cancellation returns 75. Numeric assignments are local to this lab. Stable statuses let another program respond predictably while each client can still explain its native failure in stderr.

Kotlin awaits a future and cancels it when the deadline expires. Swift cancels its URLSession task from a separate timer. C# hands a cancellation token to the HTTP operations. Dart stops waiting on a timed future and closes its HTTP client to end the outstanding request. TypeScript passes an abort signal into both response retrieval and consumption. These mechanisms have different cancellation races. If the response and deadline coincide, observation order can differ. The controlled slow route delays the server long enough to create a stable margin. This test establishes deadline observations by clients. It says nothing about rollback of server activity.

# Design the paired experiment

Start a loopback server on a free port. Loopback eliminates public service dependencies, and a server that returns predefined records lets every language face the same request sequence. One fixture jumps over a spring hour. Two fixtures collide on a fall wall clock label. UTC controls for offset formatting, and Kathmandu controls for a non-integral-hour offset. An unknown zone exercises a record-level rejection, an absent path gives 404 and a delayed response exercises cancellation.

The success criterion is exact output bytes and stable exit codes for all fixtures. Collect the elapsed process time for debugging slow executions. It includes startup and interpreter or VM overhead, so no ranking of HTTP or timezone conversion throughput follows. The local server and one host mean no public network latency or production concurrency distributions were measured. A repeat can be affected by cache state or runtime startup, but that variation does not explain a systematic wall-clock offset mismatch.

Per request, parsing a body of length n and building a field representation requires linear time and storage in n in this lab. The timezone lookup and HTTP connection work have independent costs. A production client would bound body size, handle connection reuse and log the request correlation separately. The supplied server sends small bounded data and permits only the known fixture routes in the test. These conditions keep the focus on the calendar contract and the behavior of a single request.

# Rebuild and inspect

Run `bash code/check.sh`. It builds each client in a temporary directory, preserves the Dart dependency lock and starts the Python reference service. Open `evidence/clients.csv` to compare each result. The stderr field captures native failure shapes even when the normalized exit codes agree. Read the actual toolchain versions alongside any report because bundled zone data and offset formatting can change separately from the source code.

## Exercises

**Fold collision.** Explain how both autumn instants can share a local label without sharing an instant. Give the two pairs that a correct client returns.

**Spring gap.** Calculate the two-minute elapsed change and the difference between displayed minute labels. Explain which measurement is meaningful for a duration.

**Recover from failure.** Distinguish a 404, an invalid IANA name and cancellation. Explain which of those is evidence of an HTTP response.

**Quarter-hour test.** Add the Kathmandu example to a client's regression suite. Predict both parts of the response and explain why a whole-hour assumption fails.

## Solutions

**Fold collision.** The clients display 01:30 with offsets minus 240 and minus 300. The supplied two records drive this check in all five languages. Lean's `repeated_hour` gives the non-equal UTC minutes and equal wall-clock minutes. Preserve the UTC instant or the local label and offset when serializing.

**Spring gap.** The displayed labels differ by 62 minutes while elapsed UTC time is two minutes. The visible jump combines elapsed time with a change in offset. The spring fixtures execute this comparison and `skipped_hour` checks the arithmetic.

**Recover.** Expect 69, 65 and 75 respectively. The HTTP status and invalid record both follow server responses in these fixtures. Cancellation establishes only a client-side stop. The CSV retains the underlying runtime exceptions and `typed_failures` checks the normalized distinction.

**Quarter hour.** For midnight UTC the answer is 05:45 and 345. The standalone fixture exercises each client and `quarter_hour` proves that offset applied to minute zero. A parser that splits an offset but discards its minute component would display the wrong answer.

# Research question

Could disagreement on future meeting labels be explained by zone-database versions more often than by formatting? Select UTC instants around rule changes in an independent fixture set. Compare paired results at fixed runtime and varied database versions where the runtime permits replacing them. Hold the database constant and vary formatter settings for the competing explanation. Publish all discrepant instants, observed offsets, platform versions and the exact input rules. A disagreement on a fixed offset with identical database data would refute a pure database explanation. The present experiment covers a small historical corpus and controlled failures.
