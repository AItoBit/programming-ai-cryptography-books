import VersoManual
open Verso.Genre Manual
#doc (Manual) "Closures You Can Draw" =>
%%%
authors := ["AItoBit"]
%%%

06U · Build a lexical environment viewer and use it to explain why two function calls may share a counter, while two factory invocations keep private state.

# Why did this counter remember six?

Call a factory twice. Each result can increment a counter even after the factory has returned. Then call a nested function produced by the first factory and notice that the outer counter can see its update. The questions are which function created the binding, which closures can point to it, and what happens when another binding of the same name exists somewhere else.

We implement four closures in JavaScript and Scheme and run identical trace instructions. A second, explicit environment interpreter predicts where the native function should find its count and bonus. The interactive viewer displays their owner frames from the verified trace. It does not access hidden runtime environment objects. You should know basic functions and lists, and how to read a variable assignment. No compiler internals are required.

# Chapter 1 · Draw a definition environment before drawing calls

A frame records mappings from names to locations and a link to its outer frame. A store maps locations to values. This separation matters because a binding can keep the same location while its value changes. The factory creates a fresh location named count for each invocation. Factory A starts it at zero and factory B starts it at 100. A nested closure created inside either factory gets a local bonus binding and uses the count from the outer factory. The outer function has no local bonus and resolves a zero bonus in root.

Draw the outer link from each nested definition to its factory, and from each factory to root. Root also has a count with the value one million. A lookup begins in the definition environment and stops at the first frame containing the name. Root's count demonstrates an available binding that the nearer factory binding shadows. A lookup may walk past a nested frame without a count while using the nested frame for bonus. The same closure therefore uses two different frames during one call.

Lean's [`nearest`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/lean/Closures.lean#L21) theorem says a name added at the head of the closest frame resolves to that address. The proof reduces the local lookup. [`parentFallback`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/lean/Closures.lean#L24) says that when a frame has no matching entry, lookup returns exactly what the parent environment would return. These theorems use lists to represent environment chains. Each native viewer uses an explicit frame with a parent reference and associates names with independent cells.

## Lab 1 · Find the owners before evaluating the call

Start from the first two instructions. The first calls A with delta one. The second calls A.child with delta two. Identify the owners of count and bonus for both calls and give their results.

Solution. The first closure finds count in A and bonus in root. It returns one. The nested closure resolves count in A as well, updates it to three, then adds its own bonus ten and returns thirteen. The counter in B remains 100. The trace's first two lines after the header show both owner pairs. The theorem [`nestedExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/lean/Closures.lean#L62) computes the same nested binding addresses and result for a direct delta-three call from the initial store.

# Chapter 2 · Keep the location, change only the value

An update first resolves a name, then updates exactly the corresponding store location. Each invocation of the factory creates separate cells, regardless of whether the source text naming the variable is identical. Conversely, the nested function and its outer function can deliberately refer to the same location. Their returned values may differ because each uses its own bonus, but observing the outer counter confirms that the nested call updated the shared location.

JavaScript's factory closes over a local let binding. The Scheme factory uses let and set! to change the native lexical binding. Neither native factory takes a globally shared counter as an argument. Separately the mirror frames carry explicit cells. Each trace operation evaluates the native closure and checks its result against the mirror before emitting an observation. The Python test independently computes only the two factory counters and the bonus for each closure. Agreement across all three checks is experimental correspondence for the program and the generated non-overflowing integer domain.

The theorem [`ownCell`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/lean/Closures.lean#L33) establishes the new value at exactly the addressed cell. The theorem [`otherCell`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/lean/Closures.lean#L36) proves that a different address is unchanged, with explicit inequality as its hypothesis. [`sharedExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/lean/Closures.lean#L70) evaluates a nested and an outer call after one update to the A cell and also checks that the B cell stays at 100. The Lean model uses mathematical integers. JavaScript numeric precision is not certified outside the bounded trace.

## Lab 2 · Predict the effect of calling a sibling

Immediately after the first two operations, peek at A and B, then invoke A.child with delta minus three. Give the resulting raw counters and the nested return value.

Solution. The two peeks return three and 100 without changing the store. The nested call subtracts three from the A counter, leaving A at zero and B at 100. Its return value is ten because the local bonus is added after updating the shared counter. The exact observations are in the first five trace events. The executable view highlights the two owner frames together. [`ownCell`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/lean/Closures.lean#L33) and [`otherCell`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/lean/Closures.lean#L36) separate the two store properties that explain these observations.

# Chapter 3 · Ask the caller to shadow a name

It is tempting to draw a parent arrow from a function to whoever calls it. That would predict dynamic lookup. In these programs a wrapper has a local count of one million before invoking the supplied function. The native result still depends on the factory's captured cell. The call path can change without moving the definition environment. A lexical environment may outlive the stack activation that created it when a surviving closure still has a reference.

The Lean definition applyClosure receives a caller environment and a captured environment but calls the function using its captured chain. [`callerIndependent`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/lean/Closures.lean#L81) proves that changing only the caller leaves the mathematical result unchanged. The program then exercises the same situation by invoking a native closure through a wrapper. [`shadowExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/lean/Closures.lean#L66) checks the distinct factory locations and the fact that root's count does not win over the local binding.

## Lab 3 · Construct a dynamic-scope counterexample

Make a wrapper introduce a different local count from the factory and invoke B.child. Would the caller's count affect either the returned value or B's subsequent peek under lexical lookup?

Solution. Every shadow operation invokes through precisely such a wrapper. Its local million does not enter the closure's capture. The nested function still changes only B's count and adds its captured bonus twenty. A caller-based lookup would choose different owners on the same trace, so even a coincidence of returned totals would not validate the model. The seeded trace checks all owners and both raw counters. The theorem [`callerIndependent`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/lean/Closures.lean#L81) targets the rule at the level of explicit environments.

# Chapter 4 · Inspect the trace and test the viewer

[Open the interactive environment viewer](https://aitobit.github.io/programming-ai-cryptography-books/books/programming/06-functions-and-abstraction/06U-closures-you-can-draw/code/viewer.html).

The interactive view lets you step forwards or backwards through the recorded execution. The highlighting shows the frames that own the count and bonus used in the currently selected event. It shows the post-event stored counters and returned value. Moving backwards in the viewer selects an earlier record. It does not replay mutable code backwards. This matters when explaining assignment to a reader who sees one screen at a time.

A lookup scans local entries and walks the outer link until it finds a match. If the visited frames contain a total of K name-value associations, the association-list model takes O(K) comparisons. The explicit JavaScript viewer uses a map per frame and the Scheme viewer searches a list in each frame. The actual language engines can optimize lexical access differently and are not timed here. The capture requirement is semantic rather than a promise about an exact memory representation. The check exercises 280 operations in each native runtime and tests invalid names, wrong arity and oversized arguments. The separate browser trace parser validates positive records and rejects malformed trace text.

## Lab 4 · Decide what is saved between observations

If the viewer rewinds from the nested return thirteen to the preceding state, can a subsequent click re-execute the native function with different input? Identify which representation makes this possible or impossible.

Solution. The viewer holds a verified trace, so it can only select an already recorded event. Re-executing a different branch would require an executable interpreter plus a restored store, or a deterministic replay from the beginning. The native test script performs real updates and records both cell values after each one. The display parser checks the frame identifiers, operation names, and record order. The frame ownership displayed by the viewer is supported by the executable mirror and the independent count oracle, not inferred from opaque runtime object addresses.

# A question to test with a new environment model

Can a viewer that records name-value pairs without addresses detect aliasing? Run a trace in which a nested closure shares the outer cell, then compare it with a mutant that accidentally copies the cell at definition time. Hold the initial values and bonuses constant. Alternate updates from both closures. The first subsequent read by the other closure is a potential distinguishing observation. The hypotheses are refutable by matching or diverging full sequences. The present project uses addresses in the model and deliberately invokes both directions of sharing. It reports no claim about garbage-collection retention or native closure memory use.

# Primary references

[ECMAScript language specification, Environment Records](https://tc39.es/ecma262/#sec-environment-records) defines lexical environment behavior for JavaScript. [Revised Seven Report on Scheme](https://standards.scheme.org/official/r7rs.pdf) describes lexical scope and assignment. [Chez Scheme User's Guide](https://cisco.github.io/ChezScheme/csug10.0/) documents the Scheme implementation used in the replay. [Lean 4.19.0 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the formal proof environment.

