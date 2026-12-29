# 32P publication sources

[Book.lean](Book.lean) is the English Verso manual. [Main.lean](Main.lean) emits the native single-page HTML and exports its elaborated tree for print. Use Git and Elan with the pinned Lean 4.19.0 and Verso v4.19.0-patch1 revisions. A short checkout path helps on Windows.

Run from this directory.

```sh
lake build Book
lake env lean --run Main.lean
python ../scripts/portable.py
```

The native edition is `_out/html-single/index.html`. The packaging script embeds its stylesheet, fixes empty overview anchors, removes the unused external Markdown script and writes [Accelerators.html](Accelerators.html). The included style is distributed under the [Verso license](VERSO-LICENSE.txt).

For the print edition, run these commands in a Python 3.12 environment, from the same directory.

```sh
python -m pip install reportlab==4.4.9 matplotlib==3.10.3
python ../scripts/print_book.py
```

The renderer consumes `_out/book.json`, uses DejaVu fonts from the Matplotlib distribution and draws the timing chart from [summary.csv](../results/summary.csv). The book records the archived experiment. For updated results, audit the new measurements, revise the tables, figures and interpretations, and rebuild both editions. The Verso build typesets the study. The numerical checks run separately as described in the [study guide](../README.md).
