# Staged Programs With a Meaning

[PDF](pdf/11D.pdf) · [HTML](verso/11D.html) · [Verso](verso/) · [Lean](lean/Polynomial.lean)

[MetaOCaml staging code](code/staged.ml), [independent archive inspector](code/inspect.py), [generated modules and size measurements](data/generated/) and [run evidence](evidence/).

Install BER MetaOCaml N153 with the opam switch package ocaml-variants.5.3.0+BER, plus Python 3.12 and Lean 4.19.0.

```sh
opam switch create 5.3.0+BER
eval "$(opam env --switch=5.3.0+BER)"
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```

The native fixture uses bounded nonnegative machine integers known to fit. Lean states an unbounded natural-number theorem about the model's generated AST. It does not certify the complete MetaOCaml translator or machine arithmetic for arbitrary data.
