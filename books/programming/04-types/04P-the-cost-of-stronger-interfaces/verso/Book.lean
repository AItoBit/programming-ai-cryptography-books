import VersoManual
open Verso.Genre Manual
#doc (Manual) "The Cost of Stronger Interfaces" =>
%%%
authors := ["AItoBit"]
%%%

04P · Compare two interfaces for one stateful client in TypeScript, Kotlin and Swift. Decide which invalid calls move from runtime to compile time and measure the cost on matched programs.

# Can the client send yet?

A client that has not connected cannot send. A client that has finished cannot finish again. If all three phases use the same public type, a compiler sees a value of the right type at each call. A guard must inspect that value at runtime. If the phase is in the type, the compiler can reject the same client before it runs. This is a change in when evidence becomes available. It is worth measuring the change without inferring that a tiny program predicts the cost for a production build.

The example is a local transition model. Ready becomes open after connect, send leaves an open client open and increases its total, and finish closes an open client. No network, real connection or concurrent updates are simulated. Amounts are small natural numbers in the tested cases. Readers should be familiar with functions, tagged values, and a command-line compiler. In each of the six builds the positive entry point makes one connection with two sends and then a connection without sends.

# Chapter 1 · Match the observable contract

The weak TypeScript variant stores a phase discriminant whose type contains all three tags. A function accepts the common client and uses a guard to report an invalid transition. The strong variant uses three record types distinguished by literal tags. The argument of send must be Open, and the result is Open. Finish consumes an Open value as an argument and returns a Closed value. TypeScript does not express unique ownership of values, and these functions do not try to invalidate aliases.

Kotlin's weak client has a runtime enumeration. The stronger version provides concrete Ready, Open and Closed classes under a sealed interface. Functions accept the required concrete class. Swift's weak client uses a tag, while the stronger version uses a generic Client whose type parameter names the phase. The phase is represented by a case-less enum that supplies a type but no runtime tag. The model distinguishes genuine re-use of a Closed value from calling finish twice on two aliases of an old Open value. The second remains possible with these immutable value APIs. A stateful service needs separate freshness and single-use policies if those are part of the contract.

In Lean, Client is indexed by Phase. The dynamic model receives a pair of runtime phase and total. The theorem [`runtimeMatches`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04P-the-cost-of-stronger-interfaces/lean/Client.lean#L31) proves that the dynamic step can succeed exactly when the corresponding phase transition has a constructor. Inspecting the three permitted rule forms gives both directions. The erasure lemmas connect, send and finish then show that removing a client's static index and applying the weak step produces the same phase and total. They prove equivalence for the formal operations on natural numbers. The three language implementations are compared separately through replay results.

## Lab 1 · Trace two successful clients

Start with total zero, connect, add two, add five, and finish. Then connect and finish without sending. Predict both printed lines and the types of the intermediate clients.

Solution. The first run visits Ready, Open, Open, Open, Closed and prints closed:7. The second prints closed:0. The source generator uses the same two expressions in every compiled target. Lean's [`goodTrace`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04P-the-cost-of-stronger-interfaces/lean/Client.lean#L55) proves both abstract executions. The lemma [`sendTwice`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04P-the-cost-of-stronger-interfaces/lean/Client.lean#L63) proves that summing both sends gives the same total as adding their sum once, using associativity on natural numbers. It makes no claim about fixed-width overflow outside the selected amounts.

# Chapter 2 · Ask the compilers to reject separate clients

Send before connect, connect twice and close twice. Test each error in a separate source file so an earlier error cannot mask a later one. Preserve the successful library code in every case. The weak negative client must first compile successfully and then hit the transition guard. The stronger negative client must return a compilation error of a class identifying the incorrect argument. A failed dependency load or an unrelated syntax error does not count.

The TypeScript build reports TS2345, Kotlin reports an argument type mismatch and Swift reports that the argument cannot be converted to the requested type. Across three languages the stricter compiler catches all nine negative client and language combinations. The weak variants catch the same nine at runtime. The strong sources do not use a cast to suppress the error. If a future variant accepts raw untrusted data, the validation of that data is another boundary that may still require guards.

## Lab 2 · Explain an invalid close

Read the negative close-twice generated expression. The first finish changes an Open client to Closed. Why is the result of calling finish again a compile error in the stronger version, even though a Closed value still contains a total?

Solution. A value may have a total without having the phase needed for finish. In all three strong interfaces, the required parameter is distinct from the actual returned phase. In the weak interface the same expression type-checks and the runtime tag rejects the second call. Lean's [`badTraces`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04P-the-cost-of-stronger-interfaces/lean/Client.lean#L58) proves that the abstract dynamic replay has no result for all three negative sequences. The test script records the observed diagnostic for each compiler.

# Chapter 3 · Measure the cost of making the tag static

Within each language, run five pairs. Each pair builds both interfaces from fresh output directories, alternating which one goes first. Wall-clock time includes compiler startup and writing the artifact, including Swift linking. It excludes execution and test checking. Inspect the generated program's source bytes and the size of its emitted JavaScript, JVM JAR or Linux native executable. JVM runtime libraries and Node and Swift runtime dependencies are excluded from artifact size. Compare byte counts within a language, because the three artifacts have different packaging.

Each of the six clients passed both positive traces on all five builds. The measured byte counts were consistent within each variant. TypeScript source fell from 756 to 566 bytes and JavaScript from 651 to 400. Kotlin source fell from 732 to 548 bytes and the JAR from 4,377 to 3,654. Swift source fell from 777 to 541 bytes and the executable from 34,992 to 21,320. The weaker sources explicitly contain a tag checker and a runtime error path. The byte difference measures those particular implementations, including their code structure. It does not isolate a property of literal types, sealed interfaces or phantom types.

The sample medians for strong minus weak compile time were minus 21.4 ms for TypeScript, minus 339.4 ms for Kotlin and minus 20.2 ms for Swift. The observed paired ranges were minus 355.5 to 139.3 ms, minus 664.6 to 46.5 ms and minus 203.2 to minus 2.8 ms, respectively. Some pairs in TypeScript and Kotlin took longer for the strong version. The job ran on a shared x86-64 environment reporting AMD EPYC 9V45. Ancillary setup in the environment and process startup remain uncontrolled. Five pairs cannot support a broad speed claim and the observed ranges are not confidence intervals.

## Lab 3 · Interpret the paired result

Read one language's five raw times from builds.csv. Subtract weak from strong within each pair, then find the median. Would comparing the fastest weak build with the slowest strong build answer the same question?

Solution. The script performs the paired calculation from the ordered records. For TypeScript the median rounds to minus 21.4 ms, while the worst observed positive gap is 139.3 ms. Picking unrelated extremes discards the pairing that controls part of the changing host load. The paired range reveals variation even in this small example. The formal erasure proofs support semantic comparability, not a theorem about compilation times. The static state representation does not change the constant number of state operations per call in the model.

## Lab 4 · Look for a limitation of the interface

Attempt to hold an Open value across a call to finish and reuse that earlier value. Should the type checker forbid the second line if its argument is the earlier Open rather than the returned Closed?

Solution. The phase-checking API accepts an earlier Open value when it is passed again. It is a persistent value and we impose no ownership discipline. The negative mutation intentionally uses the Closed result instead. A test suite that substitutes the old Open would be measuring alias or token freshness rather than phase checking. To model a real session that changes in place, record a version in the store and compare it at commit, or expose a genuinely consumable capability where the language permits one. The theorem [`runtimeMatches`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04P-the-cost-of-stronger-interfaces/lean/Client.lean#L31) classifies the phase of the value supplied at a step and takes no position on distinct aliases or network state.

# Reproduce and test a falsifiable claim

Set the tool commands as in the project README. The generator constructs complete inputs from the six sources and runs every positive or invalid trace. The files builds.csv and negative.csv preserve the raw measurements and diagnostic evidence. The Lean source checks the legality graph, the erasure equations and representative exercises. It does not certify any of the three compilers or a service outside this reduced state machine.

A follow-up experiment can test whether moving checks into the type system changes incremental build costs on a larger client graph. Create paired interfaces with equal APIs, generate the same number of importing files, and predeclare which public type edit should recheck each importer. Record cold and incremental compilations separately, keep artifacts and diagnostics for every run, and stratify by edit depth. A pair that invalidates the predicted importer set refutes the proposed dependency explanation. Time and bytes alone cannot identify why the builds differ.

# Primary references

[TypeScript Narrowing](https://www.typescriptlang.org/docs/handbook/2/narrowing.html) documents discriminated unions used with TypeScript 5.8.3. [Kotlin sealed classes and interfaces](https://kotlinlang.org/docs/sealed-classes.html) describes the state hierarchy used with Kotlin 2.1.21. [The Swift Programming Language, Generics](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/generics/) documents the parameterized client used with Swift 6.1.2. [Lean 4.19 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents indexed types and inductive propositions.

