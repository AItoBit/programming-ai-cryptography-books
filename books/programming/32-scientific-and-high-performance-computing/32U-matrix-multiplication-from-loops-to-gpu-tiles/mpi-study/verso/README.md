# Build the book

[Book.lean](Book.lean) is the English Verso manuscript with the results of the archived experiment. [Main.lean](Main.lean) runs Verso and exports the elaborated document tree for the PDF renderer. [Communication.html](Communication.html) is a standalone copy of the single-page edition with inline styles, local navigation and no remote script dependency. Save the HTML file locally to read it in a browser.

Install Git and Elan. Use a short checkout path on Windows. From this directory, run the following with the pinned Lean 4.19.0 toolchain and Verso v4.19.0-patch1 dependency.

```sh
lake build Book
lake env lean --run Main.lean
python ../scripts/portable.py
```

Verso writes `_out/html-single/index.html` and `_out/book.json`. The portable script embeds the Verso stylesheet, resolves same-document overview links and removes the unused external Markdown script. The included stylesheet is distributed under the [Verso license](VERSO-LICENSE.txt).

For the print edition, use a Python 3.12 virtual environment and run the following from the same directory.

```sh
python -m pip install reportlab==4.4.9 matplotlib==3.10.3
python ../scripts/print_book.py
```

The renderer uses DejaVu fonts from the Matplotlib distribution and reads the Verso document tree. It renders the manuscript tables and draws the interval chart from `../results/summary.csv`. The PDF includes internal navigation and source links. For a new experiment, rerun [the analysis](../README.md), update the prose and data tables in `Book.lean` to match the new summary and projection files, then rebuild both editions. This manual describes measured C++ behavior. It does not claim a machine-checked Lean proof of the solver.
