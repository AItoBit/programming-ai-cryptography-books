import VersoManual

open Verso.Genre Manual

#doc (Manual) "Parsing Code While People Type" =>
%%%
authors := ["AItoBit"]
%%%

03M · Replay edits in a Rust JSON editor core. Compare the incremental Tree-sitter tree with a fresh parse at every keystroke.

# Why an editor parses unfinished text

Consider typing an array one character at a time. The opening bracket already gives a syntax highlighter something meaningful to show, even though the text cannot be a complete JSON array until its closing bracket arrives. An editor has to handle this intermediate state without losing track of ranges. It should also avoid treating every keystroke as an instruction to discard all work.

We will build the edit and parse loop of a terminal-driven editor. The Rust program receives one operation per line and emits a CSV record for each update. The console is a convenient frontend for deterministic replays. The parser service and the edit protocol are the project. Familiarity with Rust structs, immutable slices, mutable values and zero-based indexing is enough to start. A working C compiler is needed to build the pinned Tree-sitter grammar through Cargo.

# Chapter 1 · Keep three coordinate systems straight

A displayed column, a Unicode scalar index and a UTF-8 byte offset can differ. The terminal protocol addresses UTF-8 byte offsets. Insertion is written as I followed by a decimal offset and a hexadecimal Unicode scalar. Deletion is D followed by the decimal offset of one existing scalar. A valid offset points to a scalar boundary. Inserting at the end is valid. Deleting there is an error. An offset inside the encoding of a scalar is always rejected. A scalar may still be just part of the grapheme a human thinks of as one character.

Tree-sitter receives an absolute start byte and the old and new end bytes. It also receives three points, measured in zero-based rows and byte columns. A line feed advances the row and resets the column. Carriage return counts as a byte in the preceding row until line feed arrives. Insertion at offset s has old end s and new end s plus the number of inserted bytes. Deleting one scalar has old end equal to its first byte plus its UTF-8 width, with new end equal to the start.

Obtain the old coordinates before changing the text. Advance the start point through the inserted bytes to get the new point. [`pointAppend`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03M-parsing-code-while-people-type/lean/Coordinates.lean#L18) proves this fold decomposes over concatenation. [`offsetOfNewEnd`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03M-parsing-code-while-people-type/lean/Coordinates.lean#L28) assumes an in-bounds start and shows that the length of the prefix plus payload is the requested new byte offset. [`pointAtNewEnd`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03M-parsing-code-while-people-type/lean/Coordinates.lean#L33) is the corresponding point equation, with a prefix defined by list take. The pure byte model assumes successful frontend validation and reasons about an abstract list of bytes.

## Lab 1 · Count bytes by hand, then replay

Enter the following commands from an empty buffer. Predict the byte columns for the last three lines and distinguish UTF-8 width from visibility.

```
I 0 e9
I 2 a
I 3 1f642
```

Solution. U+00E9 uses two bytes, LF uses one, and U+1F642 uses four. The new ends are byte two at (0,2), byte three at (1,0), and byte seven at (1,4). The final emoji can occupy a different number of display cells. [`newlineReset`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03M-parsing-code-while-people-type/lean/Coordinates.lean#L38) proves the reset for any byte prefix. [`unicodeExample`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03M-parsing-code-while-people-type/lean/Coordinates.lean#L41) computes this point on the exact seven bytes above. The Rust unit test checks the same coordinates. Sending these commands to the executable prints errors from the grammar because this buffer is not a JSON value. The byte coordinates are meaningful regardless of syntax.

# Chapter 2 · Edit the old tree, then reuse it

The Tree-sitter edit call updates the old tree's coordinates so the parser can relate its fragments to the new input. That operation alone does not produce the next syntax tree. After editing both the buffer and the old tree, pass the adjusted old tree to the next parse. Store the resulting tree for the next edit. Using the stale tree's original coordinates makes its fragments refer to stale byte positions. Accidentally discarding it can hide a reuse bug while still producing a correct fresh parse.

The independent oracle creates a second parser with the same pinned JSON grammar and parses the result without passing a previous tree. At each node the checker compares both points, the byte interval, the kind, its parent field name, and whether the node is named, an extra, missing, or marks or contains an error. Child order and arity must agree. The checker walks the tree with an explicit worklist and also compares anonymous punctuation. The reuse history flag and the changed-range count are history-dependent metadata and are excluded from this structural equality.

A Tree-sitter parse can recover from ungrammatical text by inserting a missing node or marking an error region. A node can have zero width. Checking only that both calls return a tree would miss a disagreement about where an extra comma falls. Checking only the S-expression can miss equal kinds at different byte positions. A Rust unit test uses equal kinds at different locations and distinct kinds to catch both categories of weakened comparison.

## Lab 2 · Repair an array and observe a failure

Replay an opening bracket, a digit, a comma, a second digit and a closing bracket. Delete both the second digit and the comma, then reinsert a closing bracket if you also removed it. Which state should be valid again? Try inserting inside the encoding of U+00E9 and explain how that failure differs from an unfinished array.

```
I 0 5b
I 1 31
I 2 2c
I 3 32
I 4 5d
D 3
D 2
```

Solution. The completed array at step five is `[1,2]`. Step six leaves a trailing comma, so it carries a syntax-error flag. Step seven restores `[1]`, with equal valid trees. The edit at a byte inside U+00E9 is rejected before mutation, with an unsuccessful process exit in the live negative replay. A well-formed edit can create a malformed program. [`deleteExample`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03M-parsing-code-while-people-type/lean/Coordinates.lean#L43) proves the byte-list deletion of a four-byte payload after the two-byte prefix. [`spliceLength`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03M-parsing-code-while-people-type/lean/Coordinates.lean#L22) gives the general post-edit length for an in-bounds start. That lemma does not promise that arbitrary positions preserve valid text.

# Chapter 3 · Know what your replay tests

The pinned replay includes hand-written construction and repairs of a nested JSON value, 24 pairs of scalar replacements on a complete document, and a deterministic generator adding 240 further edits. Most random edits to structured text introduce grammar errors. The structured pairs retain coverage when the file becomes valid again. Record which regime is being exercised and fetch the arguments to the first discrepant edit before changing the grammar or comparator.

On the recorded run all 338 incremental trees matched the fresh trees, including 309 after edits with error flags and 29 without. Across updates the checker compared 16,315 node instances, with a maximum buffer of 113 bytes. Independent Python code replays bytes and reconstructs CSV byte and point fields. The oracle checks positions and lengths against the actual buffer after each operation. Both Tree-sitter parser instances share their grammar and runtime implementation, so a bug common to both can evade the differential comparison. The evidence is from a small JSON corpus, not a language coverage or latency claim.

The editor makes a prefix scan in O(b) byte operations to find points and a contiguous string edit can move O(b) bytes, for b the current document length. The full comparison visits O(n) nodes for n nodes in the compared tree. Its worklist can grow with branching and depth. Those checks add work beyond the incremental parser. A production editor can replace repeated prefix scanning with a line index, and should keep the full oracle as a test mode. Actual parser reuse depends on which edit was made and which language rule it touched.

## Lab 3 · Check a multiline insertion

Run the recorded fixture and recompute the coordinates by splitting the output prefix at its last LF. Find an edit with a zero changed-range count even though the text changed. What would a test using only that count infer incorrectly?

Solution. The external checker uses the start prefix plus the payload, counts LF bytes for the row, and uses the bytes after the last LF for the column. This is independent of the Rust prefix-fold implementation. The trace contains multiple zero-count rows including step four. Contractually the changed ranges describe syntactic change, so they cannot replace byte-level change detection. [`insertExample`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03M-parsing-code-while-people-type/lean/Coordinates.lean#L45) exhibits a three-byte multiline insertion after the opening brace, a new point of row one and column two, and the unchanged closing brace at the end. Its input is bytes and its proof uses decidable equality in the Lean kernel.

# Reproduce and extend

Run the Rust unit suite and replay the visible input, compare the CSV with the versioned copy and run the independent Python checker. Build the Lean and Verso projects separately. The Lean audit lists the transitive axioms of the eight model results. It does not verify Tree-sitter, the grammar scanner or arbitrary replays. The proof statements expose the role of in-bounds hypotheses and which equations merely compute exact fixtures.

A falsifiable next experiment is to ask whether editing a single scalar near the start of a 10,000-item JSON array is cheaper than parsing the entire array anew after optimizing the line lookup. Predeclare array lengths, edit offsets and valid/error cases. Keep the comparator outside the timed region, pin dependencies and report all paired per-edit timings on the same machine and process. Alternate which mode runs first and report spread separately for small and large buffers. The shipped replay contains correctness observations only.

# Primary references

[Tree-sitter advanced parsing](https://tree-sitter.github.io/tree-sitter/using-parsers/3-advanced-parsing.html) describes editing the old tree before parsing again. [Tree-sitter Rust 0.25.10 API](https://docs.rs/tree-sitter/0.25.10/tree_sitter/) specifies the edit and point types. [Tree-sitter JSON 0.24.8](https://github.com/tree-sitter/tree-sitter-json/tree/v0.24.8) supplies the editing grammar. [Rust str documentation](https://doc.rust-lang.org/1.85.1/std/primitive.str.html#method.is_char_boundary) specifies byte indices for UTF-8 boundaries. [Lean 4.19.0 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) describes recursive definitions and decidable propositions.

