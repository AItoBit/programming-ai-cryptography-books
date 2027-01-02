import VersoManual
open Verso.Genre Manual

#doc (Manual) "Which Refactorings Preserve Behavior?" =>
%%%
authors := ["AItoBit"]
%%%

# Start with a region and an observation

A maintainer highlights three statements and asks the IDE to move them into a method. One statement returns from the enclosing function on a rare input. Moving it can change the destination of that return. Java will happily compile many rewrites which change this sort of behavior. A useful extraction rule says what the program can observe, which regions it accepts, and why accepting a region is justified.

This book builds such a rule for a small Java fragment. You need to know method calls, local variables and the difference between an expression and a statement. The Lean portion introduces lists and proof by induction. We will use a single accumulator so that data flow can be explained precisely before dealing with multiple live values. The executable emits both Java programs. You can review the moved statements, compile both forms and compare them at signed integer boundaries.

# Read the entry and exit values

The caller accepts an integer x and initializes a to x plus two. A region acts on a through a sequence of additions and multiplications by integer literals. After the region, the caller multiplies a by three and returns it. The value a is the sole live-in because the first operation can read it. It is the sole live-out because the continuation multiplies the final value. Passing a copy into a helper and assigning the return value to a restores the same value at the next caller statement.

Take x equal to four. The prefix sets a to six. A multiplication by two followed by an addition of one produces twelve and then thirteen. The continuation returns thirty-nine. Under extraction the helper enters at six and returns thirteen. An empty region returns its argument unchanged. This lets us handle the empty case with the same semantics as a nonempty list.

The Java Language Specification, SE 17, sections 4.2.2 and 15.17.1, defines these integer operations with bounded width. Treat each accumulator as a word with thirty-two bits. A negative Java display and its corresponding unsigned Lean display can describe the same word. At the maximum signed value, adding one gives the bit pattern with just the highest bit set. Multiplying that pattern by three leaves the same pattern under modulo arithmetic. This example makes signed display differences visible without relying on control flow that compares signed numbers.

# Decide legality before emitting source

The input syntax is a comma-separated list of operation tokens, each with a colon and a signed decimal operand. The laboratory also encodes disallowed operations. The parser rejects unknown or malformed tokens and the guard admits the two arithmetic forms. Its output is a list that can be interpreted by the reference evaluator and printed into either program. The implementation never interpolates an unchecked source string into a Java file.

A region is admissible if every statement is an accumulator update, each operand is an already validated integer literal, and the entry and exit consist of the accumulator alone. The selected language contains no early exit, external state, exception or observable call. For k updates the guard and emitter have linear work in the encoded input size. The emitted caller and helper together have linear source size. The live-in and live-out take one word each. This model counts source operations. It gives no prediction about JIT inlining or latency.

A direct return five is a counterexample to moving all statements unconditionally. Inline, it returns five to the caller's caller. A helper returning five can be followed by the caller's multiplication, making the resulting value fifteen. Both methods can have the same return type. Matching types is therefore insufficient for this refactoring. The rejection table also includes a branch with an early exit, a throw and a write to an outer variable. Some richer refactorings preserve these effects by translating the outgoing control flow or passing additional values. This rule leaves those transformations for another model.

# Prove equivalence at the continuation

Write run for the interpreter of an accepted list and value for the accumulator at entry. By definition run of an empty list returns value. For a nonempty list we apply the first update and recurse on the tail with the updated accumulator. The termination measure is the number of remaining operations, which decreases by one on each recursive call.

For two adjacent lists the concatenation lemma states that interpreting both at once agrees with interpreting the left list and then the right list. Induct on the left list, keeping the initial value arbitrary. The empty case is the identity. In the other case, make the first update on both sides and apply the induction hypothesis to the resulting word. It is important that the induction hypothesis accepts any accumulator value. The first step would otherwise change the value to which the hypothesis applies.

For the extraction theorem, induct on the source statement list under the hypothesis that check returns the particular accepted list. If the region is empty, check can only return the empty sequence. Both callers immediately apply the continuation to the original accumulator. If a local update leads the region, the successful check implies a successful check on the tail. Both execution paths apply the same update to the same accumulator, so the tail theorem applies. If the head is a return, throw, outer write or conditional exit, the success hypothesis is impossible. The proof never assumes equivalence for those source forms.

The declarations in `lean/Extraction.lean` are `run_append` and `extraction_preserves`. The latter explicitly requires successful checking and quantifies over every entry word. The `inlineCaller` definition is an observation model for this one continuation, with a concrete early-return clause. Unmodeled effects are excluded by the guard. Applying the theorem with the entry word computed by the common prefix covers the demonstrated caller. The Java emitter and reflection calls are tested by correspondence. Their implementation is outside the Lean theorem.

# Inspect and reproduce the comparison

Run `bash code/check.sh` with JDK 17. The driver uses javac's tool interface with the Java 17 release flag. It compiles an inline and an extracted class in the same temporary directory for each accepted region, then invokes both on a shared seven-element input set. It checks a direct accumulator evaluator as a third path. The trace cohort includes an empty region, an ordinary two-operation program, wraparound near signed boundaries and a zero multiplier that erases the previous state.

The negative rows provide the expected diagnostic, so refusal for the wrong reason fails the check. The table produced in `evidence/regions.csv` distinguishes accepted pairs and rejection cases. `evidence/Before.java` and `evidence/After.java` contain the emitted hand-trace classes. The test cases are synthetic and deterministic. The design gives a finite agreement check, with no statistical confidence interval for future Java programs. A faulty guard or a faulty emitter may remain undetected for inputs outside the fixture. Resource exhaustion, memory visibility, exception stack observations and general Java effect semantics are outside the stated observation.

# Exercises

**Trace a candidate.** Give the helper result and caller result when x equals four and the region multiplies by two and adds one. Identify which value crosses the return boundary.

**Test the identity case.** Remove all selected statements. Predict the output for x equal to four, and explain why the helper can use the same signature.

**Track a wrapped word.** Choose x two below the maximum signed integer and select a single addition of one. Give the result as both a signed Java value and an unsigned Lean value.

**Challenge the guard.** Add a return five after an update. Explain why the rule rejects it, and exhibit the difference even when the preceding update is omitted.

# Solutions

**Trace a candidate.** Entry is six, the helper result is thirteen and the caller result is thirty-nine. The helper exposes the accumulator because the continuation needs it. `trace_solution` verifies the concrete output and `ExerciseSolutions.java` exercises the Java evaluator. The fixture also compiles and executes the emitted pair.

**Test the identity case.** Entry is six and the continuation multiplies by three, yielding eighteen. In the model, the empty interpreter reduces to the identity. The declaration `empty_solution` checks the concrete result, and the Java exercise and run of the empty region check the same boundary.

**Track a wrapped word.** At entry, a is the maximum signed value. Adding one maps it to negative two billion one hundred forty-seven million four hundred eighty-three thousand six hundred forty-eight on signed display. The unsigned value is 2147483648. The call continuation preserves this bit pattern when it multiplies by three. `wrap_solution` and the Java signed-value check witness the same word.

**Challenge the guard.** The scanner rejects the return even after accepting a local update. Without that update the inline observation is five. The hypothetical caller that treats the helper return as an ordinary result computes fifteen. `early_return_rejected` states the leading-return guard property. `return_solution` proves the observation mismatch for the witness. The Java solution checks the diagnostic and the witness.

# Research question and references

Can single-entry, multiple-exit extraction be checked with a tagged return value and one extra decoder in the caller? Competing designs represent exit kind explicitly or reject a region unless the existing call site can consume it directly. Compare coverage on a frozen corpus with intentionally varied conditional exits. Then require equality of both returned values and the first externally visible write. An accepted candidate with a changed write or return disproves the rule under that contract. Separately estimate how often the resulting call sites are longer than the original region. Source growth is a usability question and does not decide correctness.

Fowler's Extract Function describes the motivating design transformation and the need to account for local variables. The Java SE 17 specification is the authority for numeric operations and for abrupt completion in sections 14.1 and 14.17. Lean 4.19.0 supplies the word operations and proof checker used for this model. See the repository README for versioned sources and reproduction steps.
