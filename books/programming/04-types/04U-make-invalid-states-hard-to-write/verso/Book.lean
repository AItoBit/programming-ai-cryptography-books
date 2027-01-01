import VersoManual

open Verso.Genre Manual

#doc (Manual) "Make Invalid States Hard to Write" =>
%%%
authors := ["AItoBit"]
%%%

04U · Use Rust ownership and F# tagged types to express the legal states of a lending library. Check changing dates separately.

# Which mistakes belong to which layer?

A reader asks to renew a book. Before looking at the clock, ask what object the clerk has. A book on the shelf cannot be renewed. A loan that already received its one renewal cannot receive another. A fresh loan is eligible for the operation but may be overdue today. The first two checks are properties of the program's input type. The last check depends on a value that arrives at runtime.

We will implement a single-copy lending workflow in Rust and F#. Each project labels the three states and makes a receipt when a loan is returned. Tests exercise both compilers on intentionally invalid operations and run the same date cases on both implementations. The Lean model connects the state graph to the runtime guards. Before reading, know variables, functions, basic records and an option or result type. We will introduce a type parameter that carries state without storing a second mutable tag.

# Chapter 1 · Decide what the states mean

An available copy has an ID and can be checked out. Checkout creates a fresh loan. A fresh loan can be returned or renewed. Renewal creates a renewed loan, which can only be returned. Either return creates an available copy with the same ID. These transitions describe one logical copy. Two copies with the same title can have different copy IDs and different active states.

Days are unsigned 32-bit ordinals in the library's civil calendar. The library fixes the day numbering outside these programs. In a fixture using January 1 as zero, 10 is January 11 and 24 is January 25. Operations take day numbers and never interpret a local time or daylight-saving transition. Checkout adds fourteen days to its date. Renewal adds seven days to the old due date. A request on the due date qualifies. A request on the following day does not. The latest checkout or renewal date is also the earliest legal date for the next action. Returning overdue is allowed and reports elapsed days beyond the deadline. This separates the facility for returning a book from the policy about renewing it.

The Lean relation names each legal state-action-target triple. [`cannotRenewAvailable`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04U-make-invalid-states-hard-to-write/lean/Lending.lean#L67) and [`cannotRenewTwice`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04U-make-invalid-states-hard-to-write/lean/Lending.lean#L71) eliminate the possibility of deriving the invalid renewal cases by inspecting all constructors. These proofs do not justify date-dependent acceptance. Dates belong to a separate model function with numeric preconditions.

## Lab 1 · Attempt both illegal renewals

Find the two negative clients in each language. Predict the rejected operations before running the compiler. Keep the failures in separate files so that the first diagnostic cannot mask the second.

Solution. An available copy has no loan to extend. In Rust the available type has no renew method. F# requires a fresh loan at that call site. A renewed loan does not match the fresh loan type and cannot use the same operation either. In the negative suite each Rust client gets E0599 and each F# client gets FS0001. The positive clients use the same library modules, so a missing library or failed import cannot pass the negative test. In Lean the two impossible derivations are the transition theorems above.

# Chapter 2 · Express a transition in each language

The Rust module uses private fields and marker types Fresh and Renewed. A loan contains the copy ID, due day and latest activity day. Its marker parameter chooses which operations are available, and PhantomData lets the type carry the marker without storing a marker value. Implement renew only for the fresh case. Implement return for either marker. Checkout, renewal and return consume self and return the new state after success. Neither state implements Copy or Clone. A compile error therefore also prevents using the same moved loan twice in ordinary safe Rust.

F# gives Available and Loan separate private union cases. The loan parameter represents either Fresh or Renewed, and the checked functions expose concrete input and output types at renew. The due and return functions are generic over the marker. F# values can be aliased. If the original immutable fresh value is retained, the program can present that value to renew again, even after obtaining a renewed value. The type guarantee here only rejects renewing the returned renewed value. Real persistence in either language also needs a unique copy key and an atomic compare-and-update operation. Loading two snapshots independently can otherwise permit double renewal across processes.

A failed Rust call returns the original state along with the error because it took ownership before checking. The caller can still act on that loan. The F# call leaves its immutable argument available, so an error by itself never commits an update.

# Chapter 3 · Guard the boundary dates

Check the date before the latest activity first. Then reject a renewal requested after the due date. Finally add seven to the old due date, rejecting overflow rather than wrapping around to a small number. Rust uses checked addition. F# promotes both operands to unsigned 64-bit integers and compares with the 32-bit maximum before narrowing. Both implementations charge a nonnegative number of late days at return. Rust uses saturating subtraction, and F# subtracts only when the actual return date is later.

For [`checkoutSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04U-make-invalid-states-hard-to-write/lean/Lending.lean#L31), a successful result yields the correct copy ID and exact start plus fourteen, bounded by the date ceiling. In [`renewSound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04U-make-invalid-states-hard-to-write/lean/Lending.lean#L38), success implies that the requested day lies between last activity and old due, the new last activity equals the requested day, and the new deadline extends the old one by exactly seven without leaving the range. To prove this, separate the Boolean cases of the guards. Failed branches have the wrong result constructor, so the success hypothesis eliminates them. The success branch constructs the three fields explicitly. [`returnSameId`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04U-make-invalid-states-hard-to-write/lean/Lending.lean#L48) proves the receipt ID and the saturated difference from the successful return constructor.

## Lab 2 · Move a renewal one day later

Checkout at day ten. Try renewals on days 24 and 25, as separate runs. Return the renewed version at day 33 in the accepted run. Give the exact due dates and late counts.

Solution. Day ten produces deadline 24. Day 24 renews the loan to deadline 31. Returning it on day 33 pays two late days. The separate request on day 25 rejects with overdue. The due-date pair appears in [`dueExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04U-make-invalid-states-hard-to-write/lean/Lending.lean#L77) and the shared fixtures. A diagnostic test alone would miss a policy bug that extends by seven from the renewal date instead of the previous deadline. The earlier day-13 request in the same corpus is designed to expose that substitution.

## Lab 3 · Keep the loan after a failed operation

Try to renew on day 25 and then return the original loan on day 25. In another run, renew on day 13 and attempt to return on day 12. Predict which operations succeed.

Solution. The overdue renewal fails, but the original loan is returnable with one late day. The compiler's ownership rule requires taking back the original value from Rust's error variant. F# reads the unchanged value directly. A return on day 12 following a day-13 renewal is earlier than the latest activity and fails. [`rollbackExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04U-make-invalid-states-hard-to-write/lean/Lending.lean#L80) computes both mathematical outcomes. The positive programs execute the recovery path and the shared corpus covers the rejected backward date.

## Lab 4 · Reach the end of the representation

Let the maximum date be 4,294,967,295. Find the latest checkout day which can still produce a loan. Can that loan be renewed immediately? Find a prior checkout for which renewal exactly reaches the ceiling.

Solution. The final valid checkout starts at 4,294,967,281 and produces the maximum as due. Another day makes checkout overflow. Even an immediate renewal would add seven to the maximum and fail. A checkout at 4,294,967,274 creates a due date of 4,294,967,288. Renewing by that date makes the due date exactly the maximum with no wraparound. The corpus tests both maximum results and the overflows. [`overflowExercise`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/04-types/04U-make-invalid-states-hard-to-write/lean/Lending.lean#L83) computes the two failing cases within the natural-number model and an explicit ceiling.

# Reproduce and interpret the evidence

Run the shared script. It executes fourteen fixed date cases in both languages, diffs normalized outputs and requires two intentional type failures per compiler with the expected diagnostic classes. The runtimes also verify the post-error return path. The evidence is for the compiled Rust module and the F# module evaluated through F# Interactive on the pinned SDK. The Lean proof covers its pure abstract model. It does not certify the Rust compiler, F# compiler or a repository transaction. Each transition does constant work on fixed-width dates and one copy. The fixtures and test harness grow linearly in the number of observations. There were no timing or throughput measurements.

A falsifiable next experiment is to compare alias reuse under two proposed library interfaces. Write a fixed corpus of valid and invalid call sequences, including a second renewal via the original fresh value, and let the compilers classify each client. Record the full flags, versions and diagnostics. Then send two updates for the same copy to a versioned in-memory store and replay both arrival orders. If two successful renewals appear for the same version, one counterexample refutes the proposed transaction rule. Classification depends on whether the experiment samples a single value, aliased values or independently loaded snapshots.

# Primary references

[The Rust Book, Encoding States and Behavior as Types](https://doc.rust-lang.org/book/ch18-03-oo-design-patterns.html) describes moving state transitions into Rust types. [F# Language Reference, Discriminated Unions](https://learn.microsoft.com/en-us/dotnet/fsharp/language-reference/discriminated-unions) documents union cases and type parameters used with F# 8. [Rust 1.85.1 integer methods](https://doc.rust-lang.org/1.85.1/std/primitive.u32.html) specifies checked and saturating arithmetic. [Lean 4.19.0 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents inductive families and checked proof terms.

