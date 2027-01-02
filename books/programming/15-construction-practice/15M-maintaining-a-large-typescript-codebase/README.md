# 15M — Maintaining a Large TypeScript Codebase

Page 19 and languages.json specify TypeScript and ESLint. The migration uses the TypeScript 5.8.3 Compiler API and a custom rule on ESLint 9.27.0 with @typescript-eslint/parser 8.32.1. Run `bash code/check.sh` with Node 22 and npm. Dependency versions and integrity data are fixed by package-lock.json. The run compiles the original and reviewed fixtures and requires specific diagnostics for the intermediate tree. The reviewed patch is declared in data/review.json and applied only at the two audited sites.

Evidence includes compiler-derived edits, lint locations, old and final expected observations, and both generated source trees. Lean 4.19.0 provides a symbolic model via `(cd lean && lake build)`. The proof is about a resolved-symbol abstraction. The fixture checks actual TypeScript and ESLint execution. The adjacent locked Verso project and PDF scripts build both editions.

Primary references consulted 2 January 2027: [TypeScript Compiler API](https://github.com/microsoft/TypeScript/wiki/Using-the-Compiler-API), [TypeScript v5.8.3](https://github.com/microsoft/TypeScript/tree/v5.8.3), [ESLint custom rules](https://eslint.org/docs/latest/extend/custom-rules) and [ESLint Node.js API](https://eslint.org/docs/latest/integrate/nodejs-api).
