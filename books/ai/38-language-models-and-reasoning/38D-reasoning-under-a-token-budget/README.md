# 38D · Reasoning Under a Token Budget

Compare repeated sampling with a learned answer selector using the same candidate streams and a fixed budget. Verify arithmetic exactly, split by puzzle template, and account for uncertainty in the held-out comparison.

[Read online](https://aitobit.github.io/programming-ai-cryptography-books/books/ai/38-language-models-and-reasoning/38D-reasoning-under-a-token-budget/verso/38D.html) · [PDF](pdf/38D.pdf) · [Verso](verso) · [Code](code) · [Lean](lean) · [Raw paired observations](data/observations.csv)

The 38D entry on page 42 of *Programming_AI_Cryptography_2026(1).pdf* specifies Python and PyTorch. Both numerical policies ran on CPU. The input tasks and proposal traces are generated locally by [study.py](code/study.py). There is no pretrained model, outside dataset or hardware claim.

## Reproduce

Versions used: CPython 3.12.16, PyTorch 2.7.1+cpu, Matplotlib 3.10.8, NumPy 2.3.5, and Lean 4.19.0. Verso uses commit `1cd32e2f2a8d4bf66b53ded8f61ff33916553f0c` through its locked manifest. Install from the volume directory in a Python environment.

```sh
python -m pip install 'torch==2.7.1+cpu' --index-url https://download.pytorch.org/whl/cpu
python -m pip install 'numpy==2.3.5' 'matplotlib==3.10.8'
python -B -m unittest discover -s code -v
python -B code/study.py data
python -B code/plot.py data/summary.csv data/efficiency.png
(cd lean && lake build)
```

The raw table records the development and test observations. Every row has a split, fitted seed, puzzle index, held-out template, cap, realized tokens, number of complete candidates, and verified outcome for both policies. The inputs, candidate draws and output columns are documented in `study.py`. The negative tests include budget failure, a tie, a shifted residue, and rejection of access to the oracle during evaluation-time selection.

## Evaluation receipt

- [Executed run and tests](evidence/study.log), [Lean build and axiom audit](evidence/lean.log), [PDF and HTML verification](evidence/editions.log).
- [Summary](data/summary.csv) and [figure](data/efficiency.png). Template -1 is the pooled result. There are 270 distinct held-out puzzles and three trained seeds. The 95% intervals are stratified paired bootstrap percentiles across puzzles, conditional on the three fitted models and the declared template set.
- At cap 32 the selector verifies 432 versus 399 answers at equal total spend of 20,400 tokens. At cap 256 the comparison is 791 versus 789 at equal spend of 203,250. The intentionally inverted cue in template 8 has a negative point difference at caps 128 and 256, with intervals spanning zero.
- Generated-proposal costs are measured as retained whitespace tokens by the documented protocol. Wall-clock time, truncated online generation, pretrained-model quality and transfer to arbitrary unseen templates are outside this experiment.

## Claims and hypotheses

| Claim | Lean declaration | Assumptions and scope |
| --- | --- | --- |
| Split and arithmetic fault | [`split_disjoint`](lean/Budget.lean#L63), [`nonzero_residue_fault`](lean/Budget.lean#L50), [`exercise_shift_fault`](lean/Budget.lean#L58) | The template lists are the declared finite sets. A fault is an integer offset strictly between zero and the positive modulus. |
| Complete proposals fit and retain order | [`collect_prefix`](lean/Budget.lean#L12), [`collect_charge`](lean/Budget.lean#L22), [`full_budget`](lean/Budget.lean#L36), [`exercise_exact_fit`](lean/Budget.lean#L44), [`exercise_abstention`](lean/Budget.lean#L47) | The remaining budget and token charges are natural numbers. The state stops at the first failed candidate. |
| Voting tie and candidate membership | [`exercise_vote_tie`](lean/Budget.lean#L74), [`plurality_returns_member`](lean/Budget.lean#L76) | The concrete tie is between 2 and 1. In the general model a returned result belongs to the pool. The PyTorch no-oracle test is a separate runtime check. |
| Ratio and same-spend comparison | [`exercise_budget_ratio`](lean/Budget.lean#L105), [`same_cost_order`](lean/Budget.lean#L110) | The exercise uses exact integer cross-products. With identical positive spend, more verified answers implies greater efficiency. |

Rebuild the checked formats from the locked Verso project. The PDF and HTML embed the same archived figure. Poppler is used for text parity and visual rendering.

```sh
python -m pip install reportlab==4.4.10 lxml==6.1.1
(cd verso && lake build manual && lake exe manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

## Bibliography

- Xuezhi Wang et al., *Self-Consistency Improves Chain of Thought Reasoning in Language Models*, ICLR 2023. [Conference paper](https://openreview.net/references/pdf?id=xIxIkdndPl#page=1)
- Charlie Snell, Jaehoon Lee, Kelvin Xu and Aviral Kumar, *Scaling LLM Test-Time Compute Optimally can be More Effective than Scaling Model Parameters*, 2024 preprint. [Primary paper](https://arxiv.org/abs/2408.03314)
- PyTorch 2.7, binary cross-entropy with logits. [API reference](https://docs.pytorch.org/docs/2.7/generated/torch.nn.BCEWithLogitsLoss.html)
