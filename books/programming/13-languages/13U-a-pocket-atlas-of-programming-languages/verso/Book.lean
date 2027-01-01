import VersoManual
open Verso.Genre Manual

#doc (Manual) "A Pocket Atlas of Programming Languages" =>
%%%
authors := ["AItoBit"]
%%%

# What counts as the same tool?

A shell pipeline breaks when its new filter prints a banner on standard output. Both filters may compute the same number while behaving differently as processes. This book builds five small filters in Python, Go, Ruby, Lua and Bash. We compare their input domain and the triples of exit status, standard output and standard error. You need a terminal, basic loops, and enough familiarity with one of these languages to read from a stream. Each chapter gives an observation you can try in the supplied lab.

The five commands share one entry point in each language. Each consumes UTF-8 input without a NUL byte on Linux. There is no normalization and no trimming. Output uses ASCII decimal digits and one line feed for numeric commands. A command named present has no output and returns an exit status. Use a pipe or redirect a file. A terminal can apply editing, echo and line conventions that are outside this comparison.

# The bytes tool

The bytes command measures the size of the UTF-8 representation. A composed e with an acute accent occupies two bytes, while an ASCII e occupies one. Compare the two before discussing any property of their display. If you treat a decoded string length as a transport length, the mismatch is visible even with one non-ASCII symbol.

Python reads from the binary buffer and decodes with explicit UTF-8. Its byte length is the length of the encoded result, equivalent to the input length on the declared domain. Go reads a byte slice. Ruby uses binary reading before attaching the UTF-8 encoding. Lua represents its strings as byte sequences. Bash uses the C locale when counting the bytes after capturing the stream in a shell variable. That input domain is narrower than the full domain of a byte counter. A NUL byte cannot be carried by ordinary Bash variables, so this atlas excludes it everywhere.

# The Unicode points tool

A Unicode scalar value is a code point other than a surrogate. Valid UTF-8 encodes a sequence of such values. The points command returns the number of decoded values in that sequence. It is not a display width tool. For a decomposed accent, the two values can appear as one glyph. An emoji and its variation selector provide another reason to avoid predicting display cells from this measurement.

Go uses its UTF-8 rune counter instead of byte length. Lua uses its UTF-8 library. Ruby counts characters under an explicit UTF-8 encoding and Python works on decoded strings. Bash uses character length in the C.UTF-8 locale. Changing that locale changes the observation, which is precisely why the harness fixes it. An implementation which uses the locale of the invoking terminal can appear correct in local trials and change its answers in CI.

# Breaks and digits

The breaks tool counts literal line feeds. It counts carriage return followed by line feed as one and leaves an unterminated final record outside the count. Why use this small contract? Scanning textual lines often supplies an implicit record at EOF or normalizes input delimiters. Counting line-feed characters is well-defined regardless of those policy choices. The fixture with alpha, line feed and beta contains two pieces of text but counts one break.

The digits tool matches only the ten ASCII characters from zero through nine. For the three-character fixture Arabic-Indic three, ASCII seven and full-width nine, the result is one. A regex digit class can depend on the runtime's Unicode settings. The implementation uses an explicit predicate or class. In UTF-8 no multi-byte continuation is an ASCII byte, so inspecting an ASCII byte for this predicate agrees with first decoding the string.

# Presence and errors

The presence tool answers a question using only the process status. Empty input returns one. A space, newline or UTF-8 byte-order mark used as data returns zero. Numeric commands report zero on empty input and exit successfully. Invalid command usage exits with status 64, empty standard output and a fixed diagnostic on standard error. A caller can therefore separate invalid usage from a legitimate negative answer.

Bash command substitution removes terminal line feeds. Capturing input that way breaks the bytes, points and breaks tools even when the algorithms that inspect their local variable are correct. The implementation instead uses read with an empty delimiter, accepts the expected end-of-file status and preserves whitespace. Shell quoting also matters for the literal backslash fixture. Compare the output bytes before claiming that shell and runtime implementations agree.

# Contracts and cost

Every count is linear in the size of input for a single memory-resident pass. Our five implementations read the complete input, so memory also grows linearly with input size. A byte-only streaming variant can reuse a fixed-size buffer. For a scalar counter, a multibyte value can straddle chunk boundaries and the decoder has to keep enough state across reads. Transferring the same append law to arbitrary byte cuts without this decoder state would be incorrect.

The Lean theorem `count_append` says that filtering the concatenation of two character lists counts the same number as filtering each side and adding the counts. In the proof each list element is visited in its original order. The filter distributes over append and list lengths add. This applies once input is decoded. `presence_is_empty` follows by distinguishing an empty list from one with a head. The named closed examples verify encoding length, combining marks, digit policy and unterminated input. The executable harness compares complete observations on a finite corpus. It does not derive any of the runtime UTF-8 decoders from Lean.

# Lab and exercises

From this volume run `bash code/check.sh`. It compiles the Go implementation and exercises the five native interfaces. Each comparison asserts status and both byte streams. The corpus includes fixed byte-sensitive cases and an exhaustive set of words of length at most two over a small four-symbol alphabet. The report saves each observation in CSV with hexadecimal streams so even invisible delimiters remain inspectable. The primary success criterion is exact equality. Timing and all-input equivalence are outside the experimental result.

**Exercise A.** Predict bytes and points for composed accented e and for ASCII e followed by a combining accent. Try both before looking at the answers.

**Exercise B.** Predict the breaks count for a single interior LF and no final LF. Then test two final LFs and suggest a mutation that the fixture detects.

**Exercise C.** Separate a false presence query from an invalid invocation in a shell script. Explain how a caller that checks only stdout could mistake one for the other.

**Exercise D.** Build a corpus combining ASCII and non-ASCII decimal digits. Show which counted characters are preserved when concatenating two already-decoded inputs.

## Solutions

**A.** The composed symbol needs two bytes and one scalar. The decomposed text needs three bytes and two scalars. The combined fixture and five implementations check both distinctions. Lean proves `utf8_and_points_differ` and `separated_marks`.

**B.** The interior LF counts once. Two terminal LFs count twice. Replacing the Bash input read with command substitution would remove them both. Check the exact bytes reported for the terminated fixture and use `no_final_break` for the model's example.

**C.** A false query exits one, while invalid usage exits 64 and writes a diagnostic to stderr. Inspect the saved triples and use a case distinction over the exit status. In Lean, `presence_is_empty` explains why the false result is associated exactly with an empty list.

**D.** The mixed fixture counts only ASCII seven. Splitting between decoded values and adding both counts works by `count_append`. `ascii_only` checks the fixture in the model. If you split bytes in the middle of a multibyte value and run decoders independently, the premise of the append argument fails.

# A falsifiable next experiment

Test whether using a streaming decoder changes answers when the cut falls at every possible byte position of the mixed Unicode fixtures. Compare incremental decoding with decoding the whole input and only then applying the filters. Preserve each cut position and full process triple. The hypothesis is equality when the decoder carries partial code points. Resetting decoder state at every cut should produce a failure on some splits. Include a byte counter as a control. A finite corpus cannot bound the behavior of every encoding configuration, so record the runtime, locale and exact cut positions.

The IEEE and Open Group shell conventions motivate separate stdout, stderr and exit status. The Go, Bash, Python, Ruby and Lua manuals explain the actual string and I/O operations. Links and commands are listed in the README. The Lean declarations prove the stated model only, with the language ports checked independently against the shared fixtures.
