import VersoManual

open Verso.Genre Manual

#doc (Manual) "Reasoning Under a Token Budget" =>
%%%
authors := ["AItoBit"]
%%%

38D · Test what you gain from drawing more candidates and what you gain from learning how to choose among the same candidates. Build a reproducible Python and PyTorch laboratory, verify arithmetic answers exactly, and keep an adverse template visible in the results.

# Start with a fair choice

Suppose two systems can spend 64 tokens on a puzzle. The first samples multiple replies and selects the most frequent answer. The second reads the same replies but scores each with a learned verifier-like selector. Giving them different candidate pools confounds sampling with selection. Here, one generator supplies a shared, ordered stream, both methods accept the same prefix under a budget, and the comparison begins only at selection.

You need basic Python, binary classification, and sums and ratios. No accelerator, pretrained checkpoint, tokenizer download, or private data is required. This is an experiment on test-time allocation using synthetic proposals. The controlled generator makes it possible to reverse one cue and observe the selection failure. It does not measure a pretrained language model.

The question is whether a reranker that uses candidate frequency, a confidence-like signal and a strategy tag improves verified answers per token on templates that were withheld from training. The alternative prediction is that a cue that was reliable in training can fail under a new template. At a fixed budget, inspect the paired difference rather than comparing results across independent draws.

# Generate tasks without leaking the held-out templates

A puzzle applies two operations in sequence to three small integers, then reduces the result modulo a positive modulus. Choose the operations from addition, subtraction and multiplication. The ordered operation pair defines the template. Number the nine pairs lexicographically in the order add, subtract, multiply. Train on templates zero through three. Hold four and five for development diagnostics. Reserve six through eight for testing. All random streams are fixed. Three trained selectors see the same test prompts and proposals.

The solver returns a trace with a strategy, a signal, an intermediate and a proposed residue. On an accurate proposal it evaluates the two operations exactly. On a faulted proposal it offsets the result by a positive integer smaller than the modulus. This always changes the residue. To see why, two residues agree precisely when the difference is divisible by the modulus. A strictly positive difference below the modulus cannot be such a multiple. Lean's `nonzero_residue_fault` proves the claim for integer intermediates. The oracle evaluates the task independently with modular reduction at each stage.

The signal changes the generator's probability of emitting an accurate proposal. A longer strategy also has a small advantage. In template eight the signal's direction is inverted by construction. This is a labeled stress test, not a data-derived claim that a naturally occurring puzzle class has this behavior. The selector sees neither the template ID nor the exact intermediate. Its inputs are the signal, the strategy tag, and the frequency of the proposed answer in that pool.

## Lab 1 · Verify a proposal and isolate the split

Use template eight, where the two operations are multiplication. Take operands 3, 2 and 4 with modulus 7. Compute the answer. Then add a fault of 2 to the intermediate result after the second operation. Explain why excluding repeated operands alone would not create the split used in this experiment.

Solution. The exact expression is 24 and the residue is 3. The fault produces 26 with residue 5. The model never trains on the multiply-then-multiply structure. A draw of different operands would still permit that structural overlap if split membership were selected independently of the operation pair. `exercise_shift_fault` checks the witness and `split_disjoint` proves exclusion of the test template IDs from training. The Python test checks the value and valid residue range and tests that the explicit split definitions do not overlap.

# Use the same budget for both methods

The tokenizer is the whitespace split of the generated laboratory text. Charge the puzzle prompt once and count every token in each accepted completed candidate. If the prompt itself exceeds the budget, emit no answer and charge zero because the request is skipped. If it fits but the first complete candidate does not, charge the prompt and abstain. Walk the ordered stream and stop at the first candidate whose entire trace would exceed the remaining allowance. Do not skip an expensive candidate to admit a later cheaper one.

This convention represents a shared-prompt budget with an externally prepared proposal stream. It measures the tokens retained by that protocol. An online model would have to manage continuation limits during generation, so it could spend tokens on a truncated candidate or repeat the prompt across independent calls. Those accounting changes belong in a different experiment. The selector adds no generated tokens in this lab, but evaluating it consumes CPU operations. Efficiency here is per token rather than per watt or per second.

For a proved invariant, write B for the unspent allowance. If the head candidate costs c and fits, take it and recur at B minus c. By induction, the recursive sum is at most B minus c. Adding c gives a result at most B. A failed fit returns the empty suffix. This also proves that the chosen sequence is a prefix, since a successful step preserves the leading candidate and a failed step stops. In Lean, `collect_charge` and `collect_prefix` express these properties, and `full_budget` includes the prompt. In Python both methods receive the single pool and the same observed spend.

## Lab 2 · Trace an exact fit and an abstention

Use the two-token prompt “one two” and a stream of two candidates each containing “answer 1”. Report spend and accepted candidates under caps 1, 2 and 4. What happens if the next candidate costs one token after a candidate fails to fit?

Solution. At cap 1, the prompt is skipped and the spend is zero. At cap 2 the prompt is charged and there are no candidates. At cap 4 exactly one candidate fits, so the spend is four. A later candidate cannot be accepted once a prior one has failed the prefix condition. `exercise_exact_fit` and `exercise_abstention` verify the arithmetic. The Python unit test checks all three paths.

# Learn to select from fixed candidates

A simple repeated-sampling baseline chooses the answer with the largest vote count. If two answers tie, choose the first encountered. The learned selector receives three features per candidate. One input is the generator's real-valued signal. One is a binary strategy tag. The third is the fraction of candidates with the same answer. The classifier uses a hidden layer of width eight with a tanh nonlinearity and a scalar logit. It learns from verified labels on training candidates by binary cross-entropy, optimized with Adam for sixty full-batch steps. At evaluation it chooses the candidate of greatest score, breaking ties by the first index.

At training time the oracle labels can affect the fitted parameters. They are unavailable during selection, which is explicitly tested by replacing the oracle with an immediate error while invoking the fitted selector. Evaluation calls the oracle only to score the chosen answer. This protocol deliberately avoids passing exact target residues, template labels or arithmetic expressions to the reranker. It leaves some experimental correlations in the proposal generator as useful controls.

A vote needs linear accumulation in the number of candidates with dictionary lookup. The same frequency pass supplies the feature for the selector. With fixed input and hidden dimensions, the network and argmax also take linear work in candidates. The constants differ. Neither operation dominates a pretrained decoder by logical necessity, and this study has no inference latency or power measurement.

## Lab 3 · Make a selector pass without its verifier

Create a tied pool in which the first answer is 2 and the second is 1. Predict the vote. Then patch the oracle to raise if called during selection and invoke the fitted model. Why would matching the answer on this test alone be insufficient?

Solution. A first-occurrence tie rule returns 2. Lean checks this example in `exercise_vote_tie`; `plurality_returns_member` gives the general membership guarantee. With the patch active, the fitted model may choose either candidate depending on its features. It succeeds only by returning an item in the pool without consulting the oracle. The Python tests check both properties. Lean's `collect_prefix` accounts for the common candidate pool and `split_disjoint` for the held-out IDs. The trained numerical parameters and selector never calling the oracle are execution properties tested in Python rather than theorems about the PyTorch runtime.

# Report the denominator and the failures

Do not average puzzle-wise percentages such as the fraction of a puzzle answered per token. For a policy, sum verified answers and divide by the total tokens spent. Multiply by a thousand only for display. The aggregate count for test includes three fitted models and repeats the same held-out prompts for each. Those repeated rows do not create more independent puzzles or new templates.

At cap 32 the common spend was 20,400 tokens across the three fitted seeds. Voting gave 399 verified answers and the selector 432. That is about 19.56 and 21.18 verified answers per thousand tokens. At cap 256, voting verified 789 and the selector verified 791, yet both produced fewer verified answers per token because the common spend grew to 203,250. Template eight showed a small negative selector difference at caps 128 and 256. The intervals for those separate differences cross zero.

The intervals in the right panel are percentile intervals for the paired selector-minus-vote difference. Resample distinct puzzle IDs within each held-out template and keep all fitted-seed outcomes together for each chosen ID. Recompute the denominator as well as the numerator in each draw. This procedure reflects uncertainty over generated puzzle instances conditional on the declared templates, proposal mechanism and fitted models. It does not estimate generalization over all operation templates, independent training corpora, or model families. Both the template and the cue inversion are fixed design choices.

Figure 1. Verified answers per 1,000 retained tokens on the left and paired differences with 95 percent conditional bootstrap intervals on the right. The points refer to CPU-run synthetic puzzle experiments. Budgets are caps. Realized spending is recorded in the data.

## Lab 4 · Prefer efficiency or accuracy on purpose

Policy A verifies six answers at cost 60. Policy B verifies seven at cost 90. Which is more efficient? How could you test whether the gain at cap 32 survives a weaker cue on new templates?

Solution. Multiply across denominators. Six times ninety is 540, greater than seven times sixty, which is 420. A is more efficient and B answers one extra puzzle. Lean verifies the example in `exercise_budget_ratio`. `same_cost_order` shows that identical positive spend reduces the comparison to the count of verified answers. To test cue dependence, freeze the trained selector and the cap schedule. Generate separate evaluation regimes with signal strength reduced and with the opposite direction. Collect matched pools for every regime. A positive paired difference in both regimes would weaken the cue-dependence explanation. A difference that decreases or reverses under the fixed intervention supports it. Archive code, random seeds and plots before testing any new threshold.

# Reproduce the experiment

Run a CPU environment with Python 3.12, PyTorch 2.7.1, and the locked plotting packages. The pipeline exports one row per split, trained seed, puzzle and budget. The summary script reports pooled and template-specific rows for the three held-out structures. `data/efficiency.png` comes from that summary. The Lean build checks the budget, fault and split claims with the stated hypotheses. It provides neither a proof of neural generalization nor a PyTorch implementation proof.

```
python -B -m unittest discover -s code -v
python -B code/study.py data
python -B code/plot.py data/summary.csv data/efficiency.png
(cd lean && lake build)
```

Wang and colleagues' [Self-Consistency paper](https://openreview.net/references/pdf?id=xIxIkdndPl#page=1) motivates aggregation of multiple candidate reasoning paths. Snell and colleagues' [test-time compute study](https://arxiv.org/abs/2408.03314) distinguishes spending on proposals and selection. Our simulation reconstructs neither benchmark. The versioned [PyTorch loss reference](https://docs.pytorch.org/docs/2.7/generated/torch.nn.BCEWithLogitsLoss.html) documents the combined binary cross-entropy operation used during fitting.
