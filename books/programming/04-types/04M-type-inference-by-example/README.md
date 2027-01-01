# 04M · Type Inference by Example

Page 8 and languages.json require OCaml and Haskell. This implementation covers a pure rank-one functional subset. The input is one ASCII S-expression per line. The emitted type scheme body is normalized and named canonically by first occurrence of each free variable. Diagnostics are syntax, unbound, mismatch and occurs.

```bash
root="$(pwd)"
out="$(mktemp -d)"
(cd "$out" && cp "$root/code/infer.ml" . && ocamlc -o ocaml-infer infer.ml)
ghc -Wall -Werror -outputdir "$out" code/Main.hs -o "$out/haskell-infer"
python3 code/check.py "$out/ocaml-infer" "$out/haskell-infer"
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python3 verso/portable.py verso/_out/html-single
python3 pdf/build.py verso/_out/book.json
python3 pdf/check_formats.py verso/_out/book.json
```

Observed toolchain is OCaml 4.13.1, GHC 9.6.6 with base 4.18.2.1, containers 0.6.7 and mtl 2.3.1, CPython 3.12.16, Lean 4.19.0, Verso v4.19.0-patch1 and ReportLab 4.4.10. pdftotext is required for the parity checker.

The suite contains 22 explicit fixtures and 300 generated cases. Lean proves the binding, variable elimination and generalization claims and checks a bounded candidate unifier against original equations. The audit records the checked theorems. It does not assert a host compiler refinement or principal typing for the whole implementation.

