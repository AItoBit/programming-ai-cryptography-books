import VersoManual

open Verso.Genre Manual

#doc (Manual) "What a Parser Preserves" =>
%%%
authors := ["AItoBit"]
%%%

03P · Compare recursive descent in OCaml, stack reduction in Rust, and interval chart parsing in Racket on the same expression language and binary corpus.

# A shared language, three different jobs

If a formatter changes the number of spaces in an expression, an evaluator may see no difference at all. A refactoring engine needs to keep the comments. A diagnostic needs the exact byte where a misplaced operator starts. We will give these requirements separate observable outputs: a syntax tree with intervals, a complete lexical partition of the source, and a diagnostic for the first impossible token or the end of an unfinished edit.

The grammar is deliberately small. Only ASCII identifiers, addition and parentheses have syntactic roles. Comments start at a number sign and run up to but exclude carriage return or line feed. Spaces, tab, form feed, carriage return and line feed form maximal whitespace runs. All input is processed as bytes. A non-ASCII byte outside a comment is an unknown byte. A byte inside a comment has no special effect unless it is one of the two terminators. Basic recursion, stacks and half-open intervals are prerequisites. The chart uses ordinary two-dimensional indexing.

```
Expr   ::= Factor | Expr '+' Factor
Factor ::= identifier | '(' Expr ')'
```

An identifier begins with an ASCII letter, followed by ASCII letters, digits, or underscores. The grammar is left recursive as written. That makes a chain associate from the left and is convenient for chart parsing. Recursive descent implements the equivalent repetition of plus and factor, folding immediately into an accumulator. Explicit parentheses appear as group nodes even when they would leave the arithmetic result unchanged.

# Chapter 1 · Preserve the byte partition

Every token carries a half-open byte interval. An interval from five to eight contains bytes five, six and seven. Adjacent tokens share a boundary, so concatenating their slices in order reconstructs the original input exactly. The report lists all intervals, including trivia and unknown bytes. The original source and those intervals together retain the bytes. The report alone omits token text. It cannot recover an identifier spelling or a comment from spans alone.

The parser reads only a projection of the complete token list, dropping whitespace and comment records. There is no second scan which silently merges neighbors. A comment after a letter therefore cannot join that letter to an identifier after a newline. Within an AST, an addition carries the byte of its plus token as well as the span from its left child's start to its right child's end. Parentheses have their own spans and bound the group. A group's interior can contain trivia. A span tells you where to find the source, so there is no reason to squeeze out gaps when computing it.

The Lean definition of significant tokens is a filter that distributes over concatenation by [`projectionAppend`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L49). [`transparentTrivia`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L53) proves that inserting a list of trivia records leaves the projected tokens unchanged, provided the surviving records themselves are unchanged. Inserting bytes before a surviving token can shift its recorded offset. The theorem concerns a list of already assigned spans. [`tokenInside`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L90) proves that a well-placed tree's overall span contains every structural token. Its hypotheses require valid and ordered spans at each node. The proof chains endpoint inequalities through joins without assuming a character encoding.

## Lab 1 · Locate a Unicode comment using bytes

Open the fixture named byte-unicode-and-crlf. Decode its hexadecimal source, then mark the opening parenthesis, the comment and the next identifier. Why is the identifier start 10 rather than 9?

Solution. The opening parenthesis starts at four. The three comment bytes from five to eight are a hash and the two UTF-8 bytes for the accented character. CR and LF take bytes eight and nine. The next identifier starts at ten. The full AST starts at zero, ends at twelve and has its outer operator at byte two. In the group the right parenthesis consumes byte eleven. [`triviaExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L171) checks the exact lexical projection and outer bounds. The executable corpus demands the complete partition, so counting a Unicode scalar rather than UTF-8 bytes would fail this lab.

# Chapter 2 · Translate the grammar into each strategy

## OCaml · Recursive descent

The parser is a pair of mutually recursive functions for expression and factor. To parse an expression, read a factor. While the next token is plus, consume it and its right factor and immediately replace the left tree. A group reads an expression between two parentheses. This eliminates left recursion while preserving left association. The parser's token index never backs up. If an expression function reads a prefix and returns successfully, its caller must still check the closing parenthesis or the input boundary. The top-level trailing token check catches adjacent identifiers.

## Rust · A stack of reduction frames

The Rust parser retains a frame for each unmatched opening parenthesis and a frame for the whole expression. A frame remembers a completed left tree and possibly a pending plus. If a factor arrives with no left tree, it becomes the first result. If a factor arrives with a pending plus, reduce the pair immediately. When a close arrives, a completed inner frame becomes one group factor for its parent. These reductions make the Rust version iterative during parsing. The finished tree is traversed to render the report.

The current frame expects its first factor, expects an operator or close after a complete expression, or expects the right factor of a remembered plus. A child frame exists only after an opening parenthesis at a point where a factor was legal. The state machine in Lean's diagnostic model abstracts these situations to nesting depth and a Boolean for expected factor. The diagnostic model does not store the constructed trees or the host stack.

## Racket · An interval chart

Use two tables indexed by half-open token intervals. One records whether the interval can be a Factor and holds its tree. The other does the same for Expr. Assign lengths in increasing order. A single identifier fills the Factor cell. A parenthesized interval gets a Factor tree from the enclosed Expr cell. An expression can be a Factor for the same interval, or it can split at a plus token between an Expr and a Factor in strictly smaller intervals. These rules only read completed cells. Compute the factor before the expression of the same width.

For completeness of this recurrence, look at the last inference rule for a parse of a given interval. Each premise falls in a shorter interval, except promotion of an already computed Factor. Induct on interval width and apply the matching construction. For soundness, each assignment is backed by a grammar rule and the induction hypothesis for its premises. The two inductive grammar interpretations are linked by [`chartSpecification`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L232): a token list is derivable as an expression exactly when there is a grammar-shaped tree emitting that list. In this grammar the right side of an addition must be a factor, so the plus used at the current level is the last plus outside groups. A plus in a group belongs to the enclosed expression.

## Lab 2 · Expose associativity and group spans

Compare `a+b+c` with `a+(b+c)`. Identify the root operator and span in each, and give the chart split that constructs the root.

Solution. The first tree joins `a+b` to the factor `c` at the second plus, byte three. The overall span is zero through five. Splitting at the first plus would require `b+c` to be a Factor. The second tree uses the plus at byte one and a group from byte two through seven, including both parentheses. The inner plus is at byte four. Both normalization outputs are in the golden corpus. [`groupingExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L174) checks the extents. The right-factor condition is built into [`treeDerivation`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L207) and [`derivationTree`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L217).

# Chapter 3 · Decide what a failed parse means

The console reports incomplete input at its total byte length, an unexpected token at its starting byte, or a domain limit on the 65th significant token. If there is a known offending token, report it. If all observed tokens were legal at their points of entry but a factor or closing parenthesis is still missing, report incomplete. The cap applies before any grammatical test in all three implementations. Bounded inputs keep recursive depth and the cost of the chart predictable. The cap does not bound trivia bytes.

An interval chart can say whether the full span has an Expr. Without further information a missing cell cannot locate the error. The Racket program runs a separate lexical-state diagnostic if the chart fails to accept the input. A Boolean for the next expected category and the parenthesis depth are sufficient for the first-failure behavior in this grammar. On seeing a plus while expecting a factor, reject at its offset. [`guardNeedsOperand`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L157) proves this rule for every remaining suffix. The Lean model returns incomplete for a dangling plus with no remaining significant tokens at the specified end, by [`danglingPlus`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L162). [`reportTransparent`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L151) shows that inserting ignored token records into a fixed-offset diagnostic input preserves the result. If the source length changes, pass the new end position.

## Lab 3 · Replay a repair

Start with the fixture partial-group and append a closing parenthesis. Then inspect double-plus, and compare the failure classifications. In a position-sensitive tool why should the empty input and the comments-only input return different offsets?

Solution. The partial group first needs a close at byte six. With the new closing parenthesis the group has extent zero through seven. A second plus cannot start a factor, so the double plus is invalid at byte two. For an empty input the end is zero. The comments-only fixture ends at byte five and is also missing a factor. The golden corpus covers both of these boundaries as well as the group repair and misplaced operator. [`recoveryExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L179) proves acceptance of the repaired token list and the error categories of the malformed lists. It does not rely on an external parser's recovery policy.

# Chapter 4 · Run agreement and recovery tests

The test runner invokes the implementations on the same separate byte files. It compares each output with golden or constructed expectations. The corpus contains 19 golden cases including CRLF, form feed, tabs, unknown bytes, comments, incomplete edits and the explicit domain limit. A seeded Python constructor makes 120 valid programs along with 120 corrupted versions. It writes the expected AST and spans while emitting bytes. The independent regular-expression oracle describes a finite lexical policy and checks every token label and offset.

The recorded test reports 259 matches for each implementation. It stitches the original bytes back together for each token stream and verifies exact recovery. There were 127 accepted cases, 127 with unexpected tokens, four incomplete cases and one at the token limit. Logs cover the observed results on this bounded corpus and seeded generator. All scanners implement the same specification, so independently generated tests and literal goldens help guard against shared mistakes. The Lean results certify the token model, its derivation and its diagnostic rules. A full refinement proof for the three external executables is still missing.

Let n be the number of significant tokens. The OCaml parser consumes tokens in linear time with recursion depth bounded by nesting. The Rust parser shifts and reduces each token a constant number of times, with nesting depth space for open frames, excluding the retained tree. The Racket chart requires O(n²) cells and can try O(n³) splits in the worst case. The interval scans are additional to the input-byte scan required in all three implementations. The tree printers can perform repeated span walks on long operator chains. The range limit and tiny fixtures preclude a general speed comparison from this experiment.

## Lab 4 · Strengthen a test without timing anything

Design a regression that a correct AST alone would miss. Then show how the diagnostic can stay invariant while the complete lexical report changes. Choose what should happen when trivia consumes all bytes.

Solution. Preserve the golden AST for the Unicode and CRLF fixture but shorten the reported comment by one byte. The AST comparison still succeeds. The lexical coverage check detects the gap when it compares the next boundary. Inserting a trivia record between two existing projected tokens does not affect the modeled diagnostic when offsets and the supplied end are held fixed. A completely trivia-only source has no significant tokens, so it needs a factor at the true EOF. [`projectionAppend`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L49) and [`reportTransparent`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/03-syntax-and-semantics/03P-what-a-parser-preserves/lean/Preservation.lean#L151) formalize the projection and fixed-offset diagnostic invariants. The replay tests the full lexical partition as well as the AST.

# A research question with a counterexample condition

Do the chart and stack classifier agree on the first impossible token for all malformed prefixes with at most 12 significant tokens? This experiment goes beyond the recorded sample. Enumerate all words over atom, plus, both parentheses and bad up to a stated length. Use the derivation relation to check accepted completions in a bounded continuation grammar. Stratify by nesting depth and first failure, save the smallest disagreement by token count and specify the tie-breaking order. Report which bounds apply to input and to any continuation. Keep error-offset agreement separate from allocation or timing measurements.

# Primary references

[OCaml 4.13 lexical conventions](https://ocaml.org/releases/4.13/htmlman/lex.html) document the host language's lexical model. [Rust 1.85.1 fs.read](https://doc.rust-lang.org/1.85.1/std/fs/fn.read.html) describes reading a file as bytes. [Racket Reference, Byte Strings](https://docs.racket-lang.org/reference/bytestrings.html) documents byte-string indexing. [Earley, 1970, An Efficient Context-Free Parsing Algorithm](https://doi.org/10.1145/362007.362035) is a primary reference for chart-based context-free recognition. The interval implementation here uses the specific grammar above. [Lean 4.19.0 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents inductive and recursive definitions.

