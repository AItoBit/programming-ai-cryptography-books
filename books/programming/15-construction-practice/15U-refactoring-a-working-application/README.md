# 15U — Refactoring a Working Application

Page 19 and languages.json assign Python and PHP. Each executable preserves a frozen invoice stage, a subtotal extraction and a final percentage extraction. Run `bash code/check.sh` with Python 3.12 and 64-bit PHP. Evidence records the exact versions and observations for all six stage implementations. An independent Decimal-based driver checks gross, discount, tax and total or a refusal. The rounding mutation witness is exercised separately.

The declared contract and manually selected inputs are in data/invoices.json. Each language takes JSON records on stdin, with `legacy`, `subtotal` or `refactored` as its positional argument. The raw stage traces appear under evidence. The Lean 4.19.0 files capture the model and are audited by `(cd lean && lake build)`. The pinned Verso project and PDF scripts reproduce both editions.

Primary references consulted 2 January 2027: [Python 3.12 Decimal](https://docs.python.org/3.12/library/decimal.html), [PHP intdiv](https://www.php.net/manual/en/function.intdiv.php), and [PHP machine integers](https://www.php.net/manual/en/language.types.integer.php).
