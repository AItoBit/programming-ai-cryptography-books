# 02P · Actor Systems Across Runtimes

Page 6 and languages.json specify Erlang, Elixir and Go. All three execute the same deterministic before/after-commit failure cases. Compiler and interpreter pins are Erlang/OTP 27.3.4.1, Elixir 1.18.3 and Go 1.24.4. Erlang and Elixir share BEAM. Go uses channels and an explicit exit notification. Python 3.12.16 validates complete trial records. Lean 4.19.0 proves the single-key abstract effect contract. Verso is pinned to v4.19.0-patch1.

```bash
export ERL_FLAGS='+S 2:2' GOMAXPROCS=2
mkdir -p /tmp/router02p/raw
erlc -Werror -o /tmp/router02p code/router.erl
erl -noshell -pa /tmp/router02p -run router main data/cases.txt 25 -s init stop > /tmp/router02p/raw/erlang.csv
elixir code/router.exs data/cases.txt 25 > /tmp/router02p/raw/elixir.csv
go build -o /tmp/router02p/router code/router.go
/tmp/router02p/router data/cases.txt 25 > /tmp/router02p/raw/go.csv
python -B code/check.py data/cases.txt /tmp/router02p/raw /tmp/router02p/summary.csv
python -B code/check.py data/cases.txt data/raw /tmp/router02p/replay.csv
cmp /tmp/router02p/replay.csv data/summary.csv
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

Raw rows record scenario, policy, repetition, attempts, offers, applied effects, duplicate applications, suppressed offers and recovery duration in nanoseconds. Zero duration is reserved for normal controls without a retry. The checker compares all non-time fields with an independent table and reports measured min, median and max by runtime and condition. A repeat should reproduce the logical fields. Latency varies by execution. The PDF generator uses ReportLab 4.4.10 and the parity check uses pdftotext.

Recovery starts after the first exit has been observed and includes a new worker and acknowledgment plus exit observation. It excludes first-attempt detection, process startup and any network or durable storage. The injected faults affect local workers only. The sink remains live and handles one logical key per trial.
