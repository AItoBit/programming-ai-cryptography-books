import VersoManual
open Verso.Genre Manual

#doc (Manual) "Maintaining a Large TypeScript Codebase" =>
%%%
authors := ["AItoBit"]
%%%

# A spelling is not a binding

A public pricing function called legacyQuote is renamed quoteFor. A global replacement looks attractive until a local parameter shares the old spelling, or a namespace property is chosen by a runtime string. This volume builds a migration for a small typed project that represents those cases and scales the underlying method to larger programs. You need imports, TypeScript's distinction between types and values, and familiarity with a command-line compiler.

The old project compiles before any edit. It contains a direct import, an aliased import, a static namespace access, two computed namespace accesses and two unrelated uses of the same spelling. The migration preserves the signature and behavior of the exported function. It is intentionally a breaking export rename, so an unchanged consumer importing that name must migrate. The goal here is to exercise that change with complete input and output evidence.

# Start from the compiler's program

Parse and type-check the original source files together. Locate the target declaration in the known API module and recover its symbol from the type checker. When visiting identifier nodes with the old spelling, compare the resolved symbol with that target. Follow compiler aliases to their definitions when permitted by the edit rule. Treat an import specifier with an explicit local alias as two different names: one resolves the export and the other belongs to callers of the local binding.

For example, a direct import and direct call both need changes. In an import with a customerTotal alias, rename the imported name and keep customerTotal unchanged. A static namespace access resolves its property to the original export. A same-name local parameter resolves to its own declaration and stays intact. Keep string literals outside the automatic rule. Even when one computed access could be rewritten mechanically, a larger project can use reflection, serialization or shared string values that require contextual review.

The code collects source spans from the AST. Apply the verified edits backwards within each file so changing a later identifier cannot shift the earlier spans. Check that the original text at every span is the intended old spelling before replacing it. This approach preserves surrounding comments and whitespace by editing only the identified spans. TypeScript still builds the compiler program and symbol table, including module resolution, before that pass. Limit the transform to the declared files and bail on shorthand positions that would change a public object key.

# Make the review queue testable

The ESLint rule visits computed member expressions. Use the lexical scope graph to establish whether the object is the project's API namespace import. This avoids flagging a function parameter that shadows the import. A literal property with a different name can be ignored. A literal old export name and a computed key on the known namespace both require review. The rule reports locations and a reason. It makes no edits.

The intermediate project is deliberately incomplete. Compile it and record the two compiler diagnostics corresponding to the old computed properties. The supplied review patch is a separate, explicitly enumerated fixture. It fixes the old literal and the constant value used at the second computed site. The final compiler run succeeds and the emitted project produces the same eight observations as the original. This workflow demonstrates an actual split between changes the analyzer makes and choices recorded for review. It leaves unmodeled reflection patterns outside the guarantee.

# Explain the formal boundary

Lean's `migrate` models a reference with a symbol identity, a spelling and a syntactic form. `direct_moves` shows that an admitted direct reference gets the replacement spelling. `skips_homonym` proves preservation of a reference to another symbol. `computed_for_review` proves that computed forms do not change under this rule. `retains_symbol` shows that rewriting a spelling preserves the logical symbol field. The proof divides into accepted and rejected cases of the same predicate.

`fixture_result` checks these three cases together on a small list. The native corpus checks that TypeScript actually supplies the intended symbols and that the rewritten text type-checks. Compiler resolution and the AST span algorithm are not modeled in the Lean theorem. Reflection, declarations outside the inspected project and runtime string protocols can need separate compatibility tests. Record the claim as scoped to the named transformation and example project.

With N syntax nodes, the walk performs O(N) visits; compiler queries and module loading have their own cost. Sorting M edits takes O(M log M). Repeated string slicing can copy O(M) times the size of one file in the worst case. A larger migration can assemble one output from disjoint spans in a single pass after sorting. Use the same semantic gate and identifier checks when exchanging the text-edit implementation.

# Reproduce the migration

Run `bash code/check.sh` to install the pinned TypeScript and ESLint toolchain in an isolated temporary directory. The original project is under data/legacy. The driver archives automatic and reviewed source trees, exact compiler diagnostics and the approved review operations. The old project and the reviewed project are compiled and executed independently. The intermediate diagnostics establish that the automated pass alone does not silently pass the remaining cases.

The observed count is five automatic edits in four files and two review sites in the fixture. That fraction depends on the example mix, not a random sample of a large production project. Before reporting a project-wide review rate, freeze a corpus of real edits, count sites by supported construction, and preserve both errors and false warnings. A compilation that succeeds can still change external effects. Include behavioral fixtures for such effects before approving a migration.

## Exercises

**Binding.** Explain why a parameter named legacyQuote in a consumer remains unchanged even if the imported function used the same spelling elsewhere.

**Alias.** Predict how an import with the alias customerTotal and its call look after migration.

**Review.** Identify which two namespace accesses require attention. Explain why the shadowing parameter does not add a third alert.

**Verification.** Compare the original, automatic-only and reviewed builds. Explain why the intermediate diagnostics are part of the acceptance test.

## Solutions

**Binding.** The TypeChecker gives the parameter its own symbol. The handchecked fixture and `skips_homonym` establish why the scoped rewrite preserves it.

**Alias.** The imported function becomes quoteFor, while the local alias and customerTotal call stay the same. The automatic source tree illustrates the result. `direct_moves` and `retains_symbol` describe the admitted symbolic change.

**Review.** The direct computed legacy-name literal and the expression using the constant key are flagged. The linter traces the variable definition to its namespace import. A local parameter found first in lexical scope is a different binding. `computed_for_review` explains why the automatic pass leaves these constructs alone.

**Verification.** Both endpoint projects compile and return the same observations. The intermediate project reports two expected diagnostics. Detecting them confirms the automated step has neither glossed over remaining users nor damaged unrelated references. The pinned driver checks exact diagnostic kinds and the final observable values.

# Research question

How much review can a data-flow extension safely remove? Freeze projects with key constants, aliases, computed calls, reflection and shadowing. Compare symbol-only and constant-propagation changes on held-out tests and count confirmed edits and false automatic replacements. A single behavior-changing automatic edit refutes a proposed safety rule for that corpus. Include negative cases where rebinding or exported object keys invalidate a superficially safe replacement.
