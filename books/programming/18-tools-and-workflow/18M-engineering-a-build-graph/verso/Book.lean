import VersoManual
open Verso.Genre Manual

#doc (Manual) "Engineering a Build Graph" =>
%%%
authors := ["AItoBit"]
%%%

# Rebuild the reason for change

A program combines values from two modules. Changing one module should rebuild that module and the application bundle that uses its output. Rebuilding the other module wastes work. Skipping the bundle can leave stale behavior. This book constructs that three-module application in Groovy and Gradle, then uses Python to predict which tasks should execute and validate the results. You need files, functions and an elementary understanding of dependency graphs.

The program multiplies its payload by a factor and adds a bias. It takes the two parameters from a generated JSON bundle. The factor source contains two and the bias source contains five. Each module transforms its source into a canonical decimal file. The application task reads those files and produces a deterministic bundle. The Python entry point interprets the result as an affine function. It gives 13 on payload four. Replacing the factor with three should change the response to 17.

# Distinguish scheduling from meaning

A task dependency tells Gradle what order to execute tasks in. An input declaration tells it which bytes affect a task's output. These two facts can be related without being identical. Gradle can schedule a producer before a consumer and still skip the consumer if all its declared inputs and outputs match a previous execution. A build that relies on ordering alone can appear healthy while serving old data.

Declare the source and compiled output for each leaf. Declare both compiled values as inputs to the application task. Also declare the final bundle as an output. The canonical file encoding is UTF-8 and JSON fields have a fixed order. The bundle contains only the numeric parameters. If it silently read a date or an environment variable, that additional value would need an explicit policy. For the laboratory the toolchain and task code stay fixed and the only edited input is the factor value.

The graph's leaves are source files. Downstream come the two independent compile tasks and then the application task. This progression is a topological order. The Python predictor walks that order and marks a task if one of its predecessors is dirty. New dirty tasks become predecessors for later tasks. A general build graph requires cycle checking and topological ordering, while this example fixes a known order so each observed transition can be inspected.

# Observe the actual builds

Run a fresh build. It should execute both compile tasks and the application task. Run it again without editing any inputs. This time all three should be up to date. Then replace factor two with three and invoke Gradle again. Factor's compiled bytes change, so the application must regenerate its bundle. The bias task still has the same source and output and remains up to date. Create another clean project copy with the edited factor and compare its bundle byte for byte against the incremental result. The Python app then executes the edited bundle on payload four.

The minimality statement concerns this graph and this edit. The changed factor is observable by the program, so factor and application are necessary within the declared tasks. Bias is unrelated. A more refined scheme could skip an application task when the producer runs but its output bytes remain identical, such as after a whitespace-only edit. Here the edit changes the canonical value. It is a positive test for full propagation along an affected path.

The test harness creates independent directories, runs Gradle offline with the local task-output cache disabled, and records actual task outcome lines. A file existing on disk cannot by itself establish whether its producer ran. The Gradle report makes task execution visible and the clean comparison detects silent staleness. The laboratory records task scheduling and output observations, rather than claiming a production build-speed improvement.

# Make the undeclared input fail

On another fresh copy, delete only the declaration of the application's compiled factor input. Keep the ordering dependency on the factor module. Build the original bundle, then change factor as before. Gradle runs the producer that notices the edit. The application task still considers itself up to date because the declared bias and its previous output did not change. Executing the old bundle returns 13 where the new specification says 17. This is an observed negative control. It explains why tests must check the artifact, rather than just whether the build tool returned success.

A real variant of this bug can involve an untracked file, a nested configuration option or a compiler tool version. Forcing a rebuild of every task prevents some stale uses but also erases the advantage of incremental builds. Repair the dependency declaration first. A conservative invalidation system can then justify why it runs a task. A cache can reuse an output only when its key contains every relevant input at the chosen abstraction level.

# Prove the graph and program claims

The Lean model computes the dirty-set rule for three task labels and supplies the application's integer equation. The warm case `stable_warm` reduces to the empty list. The factor-only case `minimal_factor_change` has exactly the factor and application. If both sources change, `both_dirty` selects all three. These are evaluations of the explicit model. They do not assert anything about Gradle internals.

The theorem `both_deps_authorize_reuse` says that equal factor and bias values yield the same function result for every payload. Its proof substitutes the two parameter equalities in the formula. The concrete declaration `exercise_outputs` verifies that 13 and 17 differ on the chosen payload. The smaller declaration `zero_payload` explains a negative case for testing: a factor edit has no effect at zero. Testing only that payload could let the stale bundle survive. The Python programs and Groovy tasks check correspondence on the selected fixture separately from the mathematical argument.

For an already ordered graph, a dirtiness propagation pass visits each node and edge once if membership tests are constant time. Comparing generated bundles costs work linear in their byte length. Tool startup, parsing and task execution can dominate such bookkeeping. This project measures which tasks run and validates the effect of their execution. It does not record a controlled performance baseline.

# Exercises and solutions

**Predict the warm result.** Which tasks should rerun after a successful build with the same inputs? None of the three under the stated settings. No source has changed and outputs remain present. Lean declaration `stable_warm` checks the empty affected set, and the harness checks all three Gradle outcome lines.

**Investigate a single edit.** Change factor to three and give the affected tasks and the result for four. Factor and application rerun, bias remains up to date, and the result becomes 17. `minimal_factor_change` gives the model's task set and `exercise_outputs` checks both numeric outcomes. The test runs the actual incremental and clean builds and compares the resulting bytes.

**Separate order from input declaration.** Remove the compiled factor from the declared inputs while leaving the task dependency. The factor producer still runs, but the consumer may skip reading its new output. The test observes stale value 13. The arithmetic witness in `exercise_outputs` is the check against correct value 17. At zero both configurations agree, as shown by `zero_payload`, so choose a payload that exposes the difference.

# Audit another build graph

Could an audit that records task file reads detect undeclared inputs without over-invalidating tasks? Choose a corpus of real tasks and separate content-bearing reads from incidental platform accesses. Keep held-out missing edges and change their source bytes under a clean-comparison harness. A missed stale output disproves completeness on that corpus. An unnecessary rebuild of the independent bias reflects a precision loss. The present laboratory supplies a positive graph, its negative control, and a prescription for checking the outputs rather than trusting task reports alone.

Run `bash code/check.sh` to reproduce the experiment and see exact observed tool versions. [Gradle's incremental-build documentation](https://docs.gradle.org/8.12/userguide/incremental_build.html) describes the input and output declarations used by the Groovy build.
