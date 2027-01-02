import VersoManual
open Verso.Genre Manual

#doc (Manual) "Architecture Through a Plugin Host" =>
%%%
authors := ["AItoBit"]
%%%

# An upgrade should preserve a visible result

A renderer gains a new adjustable lighting input. The maintainers want to ship it without forcing authors of old shaders to rebuild their plugins. A version number alone cannot answer whether that promise holds. We will retain the original WebAssembly bytes, send them through two revisions of a Rust dispatcher, and compare a complete fixed scene. You need basic Rust, integer arithmetic and familiarity with functions and exports.

A plugin executes a single function for each pixel. The first ABI takes two signed integers for coordinates and returns a signed integer intensity. The second ABI adds a strength argument. The host treats the result as a candidate intensity and accepts only the range zero through 255. Both revisions read the same existing manifest format. The second revision adds support for ABI 2 and preserves the ABI 1 argument list. The first revision declines ABI 2.

# Keep ABI and policy distinct

A descriptor has two fields, the ABI and requested capability. In this lab the renderer grants shade. The capability describes the service it provides to the caller. The deployed host exposes no imported functions to the module. A separate example asks for a palette capability; the host declines that request. The resolver inspects module imports before instantiating, so a mismatched descriptor cannot accidentally grant access to a palette provider. A host could add an explicit palette capability in a later design, together with a separately versioned declaration of its inputs and outputs.

The runtime checks the actual typed function export. A descriptor which claims an ABI still has to match the module's export name and parameter list. This check keeps manifest parsing, module validation and dispatch distinct. The scene reader uses a row-major sequence of coordinates. With width three and height two, the sample legacy function computes ten times x plus twenty times y plus three. Its output rows are 3, 13, 23 and 23, 33, 43. The new sample shader adds the supplied strength. At zero strength it reproduces both rows.

# Give the host explicit bounds

The renderer accepts a bounded module input, creates one instance in a Wasmi store, permits one linear memory with at most one 64 KiB page, and supplies a fixed fuel budget of 2,000 interpreter units for the render. It exposes no tables. One whole render shares the budget across its pixel calls. The runtime permits the host to enforce these limits at instance and execution boundaries. An ordinary shader designed for a two-page buffer cannot be used at this setting. A lawful calculation with a long finite loop can exhaust the fuel budget. Both are tested as normal admission outcomes.

Fuel is an interpreter accounting quantity. Hardware, engine versions and instruction mixes can change elapsed time per unit. Crossing the cap does not expose a partially rendered scene to the application, because we validate and accumulate all pixels before writing the output. A failure in a pixel yields a classified status and diagnostic. Production designs would additionally define a lifecycle for external resources, a calibrated latency budget and exactly which scenes define backwards compatibility.

# Compare whole artifacts

Compile the legacy module once from the text format and retain the bytes. Feed the same module file to each host revision. Compare the complete ASCII PGM header and pixels with an independent scene fixture. A comparison of just one corner or a global sum can miss a coordinate swap. Reusing the exact module file also avoids testing a recompiled plugin by accident. The lab records its SHA-256 as an identity check and saves every observed status, image and diagnostic.

Test ABI 2 at zero and at a nonzero strength. Check the older host's refusal and the newer host's handling of an incorrect export signature. Look separately at a declined capability, a module with imports that the host does not supply, a memory-bound refusal and fuel exhaustion. These tests isolate the observable reason at the public boundary. They do not establish general semantic equivalence of different runtime releases. The host revisions share a runtime and differ in dispatch support. Keep runtime changes and API evolution separate when extending the experiment.

# State the proof at the right level

`legacy_admitted` evaluates the two allowed version choices for the same ABI. `future_abi_rejected` checks that the older host declines ABI 2. `capability_rejected` and `imports_rejected` establish predicates of the explicit model. `zero_strength_compatible` establishes equality of the mathematical scene outputs. Its proof unfolds the addition of the strength, simplifies addition by zero, and maps the resulting identical function over the scene. `fixed_scene` and `fixed_scene_exposed` check the exact values.

The dispatch theorem deals with an arithmetic model and a boolean admission predicate. The executable tests exercise loading real WebAssembly modules, type checking calls, running the shaders and collecting results under Wasmi's limits. The proof makes no claim about the Wasmi implementation, the complete Wasm instruction semantics or system-level resource isolation. The published support promise is the reviewed scene and ABI matrix.

A render with n pixels evaluates n calls and retains O(n) output values before creating the image. Fuel caps guest interpreter work across the render. Module parsing and input handling have their own bounds and costs. Track both steady rendering cost and module-start cost when deciding how often a production host should instantiate a plugin.

# Laboratory and exercises

Run `bash code/check.sh`. It compiles the Rust host with pinned dependencies, converts the WAT modules to Wasm and runs the complete admission and compatibility matrix. The same binary module is used on both host revisions. Compare `data/scene.pgm` against the released evidence and read the rejection messages in `evidence/runs.csv`. The compiled modules and lockfile are retained with the proof and bibliography.

**ABI.** Name the three inputs accepted by an ABI 2 shader. Decide whether replacing the ABI 1 signature in place would preserve the older compiled plugin.

**Scene.** Compute the output at x equal to two and y equal to one for the legacy shader and for the modern shader with strength seven.

**Admission.** Compare a declined palette request and a capacity refusal for a shader requiring two pages. Which component has enough information to refuse each?

**Budget.** Explain what happens if a finite calculation exceeds the allowed fuel before writing its last pixel.

## Solutions

**ABI.** The function receives x, y and strength. An installed two-parameter export still needs the ABI 1 adapter. The matrix checks the old module on both hosts and rejects the modern ABI on host 1. The model declarations are `legacy_admitted` and `future_abi_rejected`.

**Scene.** The legacy result is 43. Adding seven gives 50. The generated WASM binaries execute those coordinates in both ports of the ABI, and `fixed_scene` and `fixed_scene_exposed` compute the two model lists.

**Admission.** The capability declaration can be declined without constructing an instance. At instantiation, the runtime checks the initial memory demand against the configured cap. The laboratory checks the distinct outcomes and links the capability part to `capability_rejected`. Memory enforcement is a runtime test.

**Budget.** The invocation yields fuel exhaustion and the host writes a diagnostic and a refusal status. No PGM is emitted. The finite-loop fixture verifies the behavior under the pinned runtime. The Lean arithmetic model constrains successful scene values and leaves the fuel accounting to that executable test.

# Research question

How predictive is the pinned fuel budget of observed wall time across shader families? Freeze scene dimensions, module versions and fuel policy. Record instruction mix, compilation time separately, and elapsed render time over repeated independent invocations. Try alternatives with identical fuel consumption but different memory behavior. If runtime ratios move substantially while fuel ratios stay near one, a one-factor time prediction fails on the selected families. Keep the published ABI compatibility results as a separate, exact check.
