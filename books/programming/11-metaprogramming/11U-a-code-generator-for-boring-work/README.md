# A Code Generator for Boring Work

[PDF](pdf/11U.pdf) · [HTML](verso/11U.html) · [Verso project](verso/) · [Lean framing model](lean/Framing.lean)

[Schema](data/schema.txt), [Python generator](code/generate.py), [generated Python and Lua codecs](code/generated/), [Python primitives](code/wire.py), [Lua primitives](code/wire.lua) and [round-trip data](data/). The generator emits per-field encoder and decoder functions for both languages.

Use Python 3.12, Lua 5.4.8 and Lean 4.19.0. Run the full cross-compiler and round-trip test with:

```sh
bash code/check.sh
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
```

[Runtime log](evidence/runtime.log), [axiom audit](evidence/lean.log) and [format parity](evidence/editions.log) record checks. The logical Lean model proves length framing and cursor composition, while the native test covers canonical decimal punctuation, UTF-8, schema validation and exact emitted bytes.
