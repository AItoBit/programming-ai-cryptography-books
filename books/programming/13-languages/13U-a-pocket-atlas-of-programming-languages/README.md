# 13U — A Pocket Atlas of Programming Languages

The catalog PDF page 17 and languages.json require Python, Go, Ruby, Lua and Bash. Five commands exist in all five ports: bytes, points, breaks, digits and present. They accept valid UTF-8 without NUL. The common laboratory compares full exit status, stdout and stderr.

- Python 3.12: `python3 code/atlas.py points`
- Go 1.22 (distribution package): `go build -trimpath -o /tmp/pocket-atlas code/atlas.go` and `/tmp/pocket-atlas points`
- Ruby 3.2: `ruby code/atlas.rb points`
- Lua 5.4: `lua5.4 code/atlas.lua points`
- Bash 5.2 with C.UTF-8: `bash code/atlas.sh points`

For example pipe `printf 'é'` to any points command. Expected stdout is `1` followed by LF. Rebuild and test all ports with `bash code/check.sh`. Exact installed patch versions and outcomes are captured in evidence/runtime.log. Data is in data/fixtures.json. The shared code and test runner give the complete executable exercise solutions. Lean 4.19.0 models the contract. Run `(cd lean && lake build)` for the audited proof library. The pinned Verso project and edition scripts reproduce the web and print editions.

Primary references consulted 2 January 2027: [Python 3.12 standard streams](https://docs.python.org/3.12/library/sys.html), [Go specification](https://go.dev/ref/spec), [Ruby IO](https://docs.ruby-lang.org/en/3.2/IO.html), [Lua 5.4 manual](https://www.lua.org/manual/5.4/manual.html), and [GNU Bash manual](https://www.gnu.org/software/bash/manual/bash.html).
