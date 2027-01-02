# Designing Least-Privilege Services

Volume 21M, page 25. Go implements a local document service, Rego defines its permissions and Lean formalizes the one-document transition model. The service has no network endpoint. A trusted local operator supplies a fixed session identity and the per-request parser rejects identity fields.

Run `bash code/check.sh` on Linux x86-64 with Go. It checks the official OPA 1.4.2 artifact digest, tests Rego and Go, runs the Go race detector and verifies the expected local CLI output. See the [role matrix](data/decisions.csv), [test output](evidence/runtime.log), [demo replies](evidence/demo.jsonl), [Go source](code/service.go) and [policy](policy/documents.rego). Run `cd lean && lake build` for the [proof library](lean/Policy.lean).

For a manual run with `opa` on PATH, change to the `code/` directory and execute `go run . -actor bob -role viewer`. Send `{"id":"private","action":"read"}` then `{"id":"public","action":"read"}` on separate lines. The local demo uses synthetic documents and makes no production authentication or timing claims.
