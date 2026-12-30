import VersoManual

open Verso.Genre Manual

#doc (Manual) "Can AI Propose Invariants That Lean Can Prove?" =>
%%%
authors := ["AItoBit"]
%%%

42F · A laboratory in proposing, checking and measuring loop invariants. Begin with a three-step integer loop, write its proof in Lean, and then see which of those proofs a small learned proposal ranker can find under a fixed budget.

# The value of an invariant

A running total is easy to predict at the first three loop heads. What gives you the right to predict it after a million iterations? The answer is a statement about every legal loop step. If the statement is initially true and one arbitrary guarded step preserves it, induction carries it through the execution. A third argument turns the statement at exit into the claim the caller asked for.

This book assumes integer arithmetic, simple Python loops, and familiarity with variables and theorem statements in Lean 4. You can read the mathematical argument without a theorem prover. To verify it yourself, use the pinned toolchain in the companion project. Start with the worked run in Chapter 1, then compare the three proof obligations. The later chapters build a Python candidate generator and a learned ranker, connect them to Lean, and report the result on a separate set of loops.

Two questions structure the experiment. First, can a learned ranker put certifiable proposals near the front of a small list on new loops? Second, what happens when the proposal language cannot describe a relationship the loop needs? A positive result on the first question cannot answer the second. We evaluate both on the same predeclared families, with the same candidate language and the same proof procedure for every ordering.

# Chapter 1 · From a trace to a statement

Use exact mathematical integers for all three state coordinates. At a loop head, the counter is i and the accumulators are x and y. The input n is a natural number giving the number of iterations. It is fixed for the whole run. We initialize i to zero, x to 2n plus 1, and y to zero. The body subtracts 3 from x, adds 4 to y, and increments i by one. The guard is i less than n.

For n equal to 3, the head states (i, x, y) are (0, 7, 0), (1, 4, 4), (2, 1, 8) and (3, -2, 12). The fourth row is the exit, and it appears in the trace because the state is recorded before checking the guard again. A candidate invariant is x equals 2n plus 1 minus 3i. To initialize it, substitute i equal to zero. To preserve it, subtract 3 from both sides and replace i plus one with the new counter. To obtain the result at exit, substitute i equal to n. This gives x equal to 1 minus n. The proof uses no bound on how large n may be. With n equal to zero the guard starts false, so the initial state supplies the answer.

The implementation records each head in a Python generator. Python's mathematical-integer-like arithmetic supports the model for the sizes we use. A fixed-width translation would need separate overflow conditions. For example, an 8-bit signed accumulator cannot hold an initial value of 201 when n is 100. Our Lean state uses unbounded integers, so the certificate cannot settle whether that fixed-width translation behaves the same way.

From the volume's code directory, the benchmark's own case constructor makes the example reproducible in a Python prompt. The six integer coefficients are the input coefficient, constant and increment for x, followed by the same three for y.

```
from benchmark import Case
example = Case("worked", "manual", 2, 1, -3, 0, 0, 4, "x", 0)
assert list(example.states(3)) == [
    (0, 7, 0), (1, 4, 4), (2, 1, 8), (3, -2, 12)
]
```

## Lab 1 · Trace an exact run

Write down the four head states for n equal to 3 and predict the zero-iteration run. Then identify a negative input and decide what the executable interface should do.

Hint. The first row is the initial state. The fourth row follows three applications of the body.

Solution. The states are the four rows above. At n equal to zero the only state is (0, 1, 0), so x equals 1. The Python interface rejects n equal to -1 because the run takes a natural number. The Lean theorem for the worked loop takes a natural input by construction. The solution in `test_lab1_accumulator_and_negative_input` checks the full trace and the exception. Lean's `workedTrace` checks the exit and zero cases, and `workedCorrect` proves the exit formula for arbitrary natural n.

# Chapter 2 · Earn a certificate with three proofs

A `Problem` contains an initial-state function, a one-step transition, and an exit specification. An invariant is a predicate of the input and the state together. `Initialization` requires the predicate at the initial state for every nonnegative input. `Preservation` quantifies over every guarded state with a nonnegative counter. It assumes the proposed predicate and asks for the predicate after one step. `Exit` quantifies over states with counter equal to the input and asks whether the predicate is strong enough to imply the requested postcondition.

The equality at exit is justified by the counter discipline. The initial counter is zero, and the transition increments it by exactly one. By induction, the counter at head k equals k. When k is less than n the guard holds, and when k equals n the guard is false. This also proves termination, since n minus k is a nonnegative integer that strictly decreases on every guarded step. `iterationIndex` proves the counter equation. `invariantAtHead` proves the predicate for every k up to n. In its successor case, the induction hypothesis applies to the preceding k and the counter equation establishes the guard. `certifiedExit` plugs k equal to n into both results and applies the exit obligation. The theorem accepts the start and increment facts as hypotheses. Each generated certificate supplies those facts by reduction for its own program.

The universal premise in preservation is stronger than testing a few states from a trace. In fact, it may include states that the original program never reaches. That strength makes modular induction possible. If a predicate is true only along the reachable states but fails under preservation on an assumed state, refine the predicate to capture the facts the proof needs. A prover failure is not itself a counterexample. It may tell you that the invariant is too weak, that your arithmetic tactic did not close the goal, or that the program was encoded incorrectly.

The declaration below is executable in Lean after importing `LoopProof` and opening `Invariant42`. The simplification step exposes the integer expressions defining the program and invariant. The final arithmetic step proves that the new x value equals the predicted x value at the new counter. It has no reason to inspect a sampled trace.

```
example : Preservation worked workedInvariant := by
  intro n s hlo hhi h
  simp [worked, workedInvariant] at *
  omega
```

A tautology illustrates the distinction. The predicate True initializes and preserves immediately. It does not imply x equals 1 minus n at exit, because it admits an exit state with n equal to 3 and x equal to zero. Conversely, an invariant that adds 1 to the right-hand side of the worked formula is already false at entry. Changing the drift coefficient from -3 to -2 leaves initialization intact but fails after the first body execution. These three failures suggest different corrections. Check the stage before changing the syntax of a candidate.

## Lab 2 · Diagnose the first broken assumption

Consider True, x equals 2n plus 2 minus 3i, and x equals 2n plus 1 minus 2i. Find a failed proof obligation and a concrete state for each.

Hint. Try the first two heads before searching for an exit state. Exit may use a hypothetical state that the invariant admits.

Solution. For True, use n equal to 3, i equal to 3 and x equal to zero. It satisfies the predicate and exit counter but violates the goal. For the shifted offset use n equal to 3 at the initial state, where x is 7 and the wrong formula expects 8. For the shifted drift, the first head satisfies the formula and the next has x equal to 4 where the formula expects 5. The test `test_lab2_find_failure_modes` builds these candidates from the grammar. Lean checks the concrete witnesses in `negatives`. Each witness targets the implication that failed.

# Chapter 3 · Generate proposals before invoking Lean

The benchmark asks about small numerical programs whose two accumulators follow independent increments. In the delayed family, x also receives a nonzero extra increment whenever the old counter is at least two. The postcondition names one projection of the state, chosen from x, y, x plus y, or x minus y. A program specifies coefficients, fixed increments and a required projection. When a delayed program uses x in that projection, its final value includes an extra contribution proportional to the number of guarded steps at counter values at least two.

The grammar proposes an equality between one projection and an affine expression in n and i. To recover three candidate coefficients, measure the projection at (n, i) equal to (0, 0), (1, 0) and (1, 1). The first value fixes the offset. The first difference as n changes fixes the input coefficient, and the difference along the one-step run fixes the drift. Each projection supplies that equality and two one-coefficient mutations. A thirteenth candidate is True. Mutations serve as controls. They are useful for teaching the ranker, and explicit false obligations test the Lean interface.

The proposal language can express a correct invariant for the worked example with negative drift, and it can express a conservation law between accumulators. Suppose x moves from 5 to 7 and y moves from -1 to -3. Their sum stays 4 even though both coordinates change. An invariant of the sum can establish a sum postcondition without separately characterizing either coordinate. A proof about x alone generally leaves y unconstrained. That is why a mere trace fit does not always put the useful proposal ahead of the individually true ones.

The candidate text is rendered by a fixed emitter. Its data are small signed integers and names drawn from the grammar. Python cannot inject arbitrary Lean code through a proposal. Each obligation is attempted with simplification and Lean's linear-integer-arithmetic tactic. Trials record stage outcomes. Unexpected diagnostics cause the run to fail. A stage rejected by the tactic is recorded as uncertified; separate counterexamples or proof arguments are required to call the predicate false. The final certificate module contains only successful candidates and is compiled again in a clean Lean process with warnings as errors. The audit prints the axioms of the resulting end-to-end theorems.

## Lab 3 · Find a case the grammar cannot express

Change the worked loop to start x at zero and add 1 on every step, plus 1 whenever the old counter is at least two. Let y stay zero. Use the first three head values to propose a simple invariant. Then try n equal to 3 and repair the invariant.

Hint. Count the old counter values 2, 3 and onward below the current head.

Solution. The first three head values are 0, 1 and 2. Thus x equals i fits every run of length at most two. At head 3 the extra increment has executed once and x equals 4. The repaired invariant is x equals i plus max of zero and i minus two. For i below two, adding one to i makes the delayed count stay zero. For i at least two, it increments the delayed count by one. This gives the step equation that `delayedStep` proves. `branchCertificate` uses it to prove the three obligations; `branchCorrect` completes the proof for all natural n. The trajectory test `test_lab3_delayed_step_and_broader_grammar` compares the two formulas and the executable loop.

A different slope cannot save the original expression. On a single input with n at least three, an affine expression has one constant term after n is fixed. Values zero and one fix that constant and slope to zero and one. At index three it then gives three. Lean checks this calculation as `noAffineSlope`. For variants with nonzero extra increment, the same first-difference argument contradicts an affine formula for a projection that contains x. An affine formula about y alone does not constrain x at exit. The handwritten proof changes the proposal language in a controlled way. Its success is kept outside the automatic coverage count.

# Chapter 4 · Fit a ranker and keep the test set separate

Candidate generation defines what can be proposed. Ordering decides which proposals receive a limited proof budget. The learned component is logistic regression over four features: a bias term, the fraction of short-trace states satisfying the candidate, whether the candidate projection matches the projection in the goal, and whether the predicate is True. The shared projection is available from the public specification before running Lean. It reveals which expression the goal mentions, but cannot certify initiation or preservation. The model consumes no proof text or score from the held-out loops. Eight training loops provide positive and negative labels by running the three obligations. Weights are fitted by deterministic batch gradient descent on logistic loss with L2 shrinkage of the non-bias weights.

There are eighteen test loops. Six use previously seen x or y goal shapes with new coefficient vectors. Six use the sum or difference, which was not used as a training goal. Six have a delayed change in drift. Their candidate-fitting and feature traces use only inputs zero, one and two, which do not expose the change. All coefficient vectors are distinct. The workload is generated with seed 42046 and retained as a table, so this is a held-out test of one synthetic generator. It is not a claim about any pretrained language model or about arbitrary generated code. The learned step estimates an ordering from certified training examples.

Use four orderings of the same pool. The seeded shuffle is the budget baseline without evidence. The trace-only ordering prefers high trace agreement and uses a fixed candidate enumeration for ties. The structural reference prefers the projection in the goal, then trace agreement. The learned ordering uses the fitted weights. Give each method one, three or six candidate attempts. For a specific loop and method, coverage means at least one of those candidates compiles with all three obligations and belongs to the successfully recompiled certificates. Exhaustive evaluation first records the outcomes of all thirteen candidates. A ranking is scored by reading those frozen verdicts in its own order, which simulates an independent fixed-attempt budget without rerunning the same candidate for multiple methods.

A budget counts candidates. Each attempted candidate generates three obligations, and their proof costs can differ. No experiment here measures a time advantage. With C candidates, S short sample states, and B optimization passes over M training rows, feature work grows as O(C S) per loop and fitting as O(B M) for these four fixed features. Sorting C candidates takes O(C log C). Lean proof cost depends on the obligations, and the data from this book do not bound its general complexity. Enumerating a richer grammar increases C and may require separate proof-cost measurements.

## Lab 4 · Recompute coverage from the evidence

Find the first certified position of each held-out loop for a chosen method. Explain why the grammar ceiling is independent of the ordering. Then compare your result with the three budgets in `coverage.csv`.

Hint. A blank success set remains blank under every permutation. The report uses position zero to represent this absence, so filter it out before comparing against the budget.

Solution. For each candidate, multiply its three Boolean stage flags. Read this sequence in the chosen ordering and take the first position with product one. Count the positions that are positive and at most the budget. The per-loop value is in `placements.csv`, and the underlying obligations are in `candidates.csv`. The Python solution reconstructs the fitted model only from training rows and repeats the held-out lookup. The Lean lemma `budgetMonotone` proves the arithmetic that coverage at one budget implies coverage at any larger budget for the same position. `noBudgetWithoutCertificate` checks the position-zero rule.

# Chapter 5 · Read the result and its uncertainty

The experiment checked 338 candidates across eight training and eighteen held-out loops. In total, twenty final theorems recompiled and passed the axiom audit. Eight came from training loops and twelve came from held-out loops. Each of these twenty loops had exactly one certified candidate among the thirteen proposed. The other six held-out loops had none.

```
Method                       1 attempt       3 attempts       6 attempts
Seeded shuffle                  1/18              3/18             11/18
Trace agreement only            0/18              6/18             12/18
Goal projection then trace     12/18             12/18             12/18
Learned ordering               12/18             12/18             12/18
```

At budget one both goal-aware methods certified all six new affine cases and all six sum-or-difference cases. The trace-only method first certified the six affine cases at budget three. Its fixed tie order placed the matching projection for the sum and difference later, since several projections agreed with every short trace. All four orderings missed all six delayed cases even when allowed all thirteen candidates. A learned ranking did improve over the trace-only ordering at short budgets, but the simple rule using the same public goal feature matched it exactly. These results do not establish an advantage from fitting weights.

For the shuffled baseline the sole valid proposal is equally likely to land in any of thirteen positions on a representable loop. If the positions were sampled uniformly by an independent shuffle per loop, the expected number of covered loops at budget k would be twelve times k divided by thirteen. At six this is about 5.54. The recorded seed gives eleven successes at six. This difference is a reason to retain the seed and the exact expectation when interpreting a single shuffled baseline. Neither number conflates random ordering with missing expressiveness.

The aggregate numerator combines two distinct phenomena. Ranking success on representable tasks concerns whether a good candidate was tried soon enough. Failure on a delayed task can instead be a representational limit. Reporting the families separately makes the two visible. The appended Lean certificates check individual loops and the reported coverage counts remain experimental observations. The arithmetic theorems about budgets are independent of whether we sampled representative loops. The generated module also checks 156 finite correspondences: for each of the 26 cases, it compares all three exit coordinates from Python with Lean at inputs zero, one, two, three, five and eight. This tests the emitter at the branch boundary and elsewhere. A general theorem connecting the Python runtime to the Lean semantics is separate work.

Repeated reruns of this deterministic protocol on the same fixture should produce identical evidence files. Those reruns check reproducibility, not the uncertainty of an empirical study. Six held-out loops per family means a single success changes that family's reported coverage by about seventeen percentage points. On all eighteen it changes the total by about six points. The split varies coefficients within narrow templates, and the delayed family was deliberately chosen to stress expressiveness. A sampling interval based on independent real programs would describe variation for a different population. We report the visible family dependence and do not interpret these fixed-fixture fractions as deployment probabilities.

# Chapter 6 · A stronger experiment you can falsify

On these tasks the goal's projection can be read directly. That is an unusually strong cue. It is plausible that the learned model succeeds because training teaches it to combine that cue with trace consistency. It is also plausible that this dataset never needs learning because the two hand-designed signals are enough. A fair experiment can separate the explanations by introducing goals involving inequalities and multiple projections, in which no single syntactic match identifies the useful invariant. Freeze the families and budgets before fitting, require both a deterministic structural reference and a seeded shuffle, and report coverage on whole families excluded from training. If the learned ordering fails to improve at the same candidate budget, the claim that it helps in that setting is refuted.

The delayed family suggests a second experiment. Extend the grammar with a small number of hinge terms found by tracing multiple loop lengths. First compare exhaustive certificates with and without that change. Then compare the top-three orderings on the same enlarged grammar. If exhaustive success rises but the fixed-budget result does not, the grammar problem has shifted to a ranking problem. If exhaustive success remains unchanged, check whether the hinge is expressed in the right variable or whether the proof procedure still lacks a needed lemma. Preserve negative cases and separate syntactic guess failures from certified counterexamples.

Reproduce the experiment from the volume directory. The first command regenerates the archived data and final Lean module. Run it in a fresh directory to compare without altering the published files. The second runs the executable lab solutions. The last builds the mathematical library separately from the Verso manuscript.

```
python -B code/benchmark.py --out /tmp/invariants-42f \
  --certificate /tmp/invariants-42f-certificates.lean
python -B -m unittest discover -s code -v
(cd lean && lake build)
```

The companion README links each mathematical claim to its declaration and gives the edition commands and exact software versions.

# Sources

Robert W. Floyd's 1967 [Assigning Meanings to Programs](https://userweb.cs.txstate.edu/~rp31/papers/Floyd.pdf) gives the foundational flowchart reasoning behind attaching predicates to program points. Michael D. Ernst and colleagues, [The Daikon system for dynamic detection of likely invariants](https://homes.cs.washington.edu/~mernst/pubs/daikon-tool-scp2007.pdf), Science of Computer Programming 69, 2007, explain the role of observed executions in proposing likely properties. Our three coefficient samples and deliberately failing delayed trace provide a small reconstruction of that distinction, with a different grammar and a separate kernel check.

Haoze Wu, Clark Barrett and Nina Narodytska, [Lemur: Integrating Large Language Models in Automated Program Verification](https://arxiv.org/pdf/2310.04870), ICLR 2024, combine model-guided proposals with automated verification and formulate rules for accepting the results. The present lab reproduces the separation between proposal and proof using a small learned ranker and explicit Lean obligations. It does not reproduce their language-model or benchmark results. The [Lean language reference](https://lean-lang.org/doc/reference/latest/ValidatingProofs/) explains why proof checking and inspecting the statement are different tasks. The edition's executable evidence is pinned to Lean 4.19.0 and the bibliography was checked on 30 December 2026.
