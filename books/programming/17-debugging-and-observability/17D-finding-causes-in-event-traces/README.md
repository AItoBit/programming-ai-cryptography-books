# 17D · Finding Causes in Event Traces

Page 21 of the catalog PDF and languages.json specify Python and R. Run `bash code/check.sh` with Python 3.12 and base R. The script records exact runtime versions, executes the paired counterfactual witnesses and builds the evidence CSV files. The Python simulator and R analyzer read versioned data under the volume path. Seed and jitter bounds are fixed in `data/design.json`. `evidence/events.csv` stores observed events, `evidence/episodes.csv` stores the intervention outcomes and `evidence/comparison.csv` records the observed comparison.

The model has two possibly redundant upstream sources and a warning with a shared parent. Its comparison diagnoses the direct modifiable cause among the two recorded candidate events. `shared_clears` concerns a distinct upstream intervention. Removing a warning is a surgical intervention by definition here. Real systems may have other pathways or measurement side effects.

Build with `lake build` from `lean` using the pinned Lean 4.19.0. [Causality.lean](lean/Causality.lean) proves the intervention equations, the observationally indistinguishable example and the exercised failures under the stated Boolean model. The timestamp band proof assumes at most 20 ticks of jitter. The R results are finite counts on repeated synthetic configurations and no causal inference about observed production incidents is claimed.

Build the Verso project with `lake build manual` and `.lake/build/bin/manual` under `verso`. From the parent run `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json`, and `python3 pdf/check_formats.py verso/_out/book.json`.

Primary reference: Judea Pearl, [Causal diagrams for empirical research](https://bayes.cs.ucla.edu/R218-B.pdf), Biometrika 82(4), 1995, pp. 669–710.
