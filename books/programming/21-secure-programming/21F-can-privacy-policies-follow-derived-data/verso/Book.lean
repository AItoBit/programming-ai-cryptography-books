import VersoManual
open Verso.Genre Manual

#doc (Manual) "Can Privacy Policies Follow Derived Data?" =>
%%%
authors := ["AItoBit"]
%%%

# A public-looking answer can depend on private facts

Two tables contain public row identifiers and matching keys. You join them and report pairs of identifiers. All reported fields are public, but the choice of which pairs appear can reveal a private fact. Suppose a row with public identifier one in the left table matches a row with public identifier two in the right table exactly when their private keys are equal. Returning the pair exposes whether that equality holds. Hiding the keys in the output does not make the report public.

This laboratory builds a two-query language with a Rust checker, a SQL implementation that computes reference results, and Lean proofs of preservation for approved reports. We compare five paired inputs whose public views agree. The experiment measures how often a conservative static policy blocks a report whose output agrees on a labeled pair. You should know equality joins and structural reasoning on lists. Read the schema and trace the unit cases before running both interpreters.

# Model the schema and the observation

A row has a public identifier, a public key and a private key. An input contains two finite tables, left and right. Each table has unique row identifiers in a given scenario and world. The query chooses one key, public or private, applies an inner equality join on that key and projects only the two identifiers. Output is the complete ordered list of matching identifier pairs after sorting. This observes multiplicity and emptiness, not just a single selected row or an aggregate count.

The static rule labels a report public only when the join key is public. The identifiers in the projection are public, but the selection operation must also be public. If a key is private the matcher may reveal its equality through the output's presence and multiplicity. SQL runs both variants in a local test on synthetic rows. The SQL oracle is not a public interface. The Rust program separates its offline audit from its policy decision. Use the decision before any public output of rows. Nothing in this exercise grants an untrusted caller access to the audit stream, and the data are entirely synthetic.

A direct evaluator has cost proportional to the product of left and right row counts, then sorts the resulting pair list. The Rust tool follows that structure to make its correspondence to the model easy to inspect. SQLite may choose an index or other execution strategy, so no timing is inferred from the Rust complexity claim. The static decision itself checks a two-member key vocabulary and does not depend on table size.

# Derive why the public join preserves privacy

Two inputs agree publicly if their left tables have equal ordered lists of public identifiers and public keys, and their right tables do as well. The Lean definition `publicKey` supplies that projection. The theorem `allowed_join_equal` assumes both equalities and concludes that the complete public join result lists are equal. By definition, public join first maps each table through that projection and then combines the resulting lists. Replacing the left and right projections by equals leaves exactly the same computation. This argument holds for arbitrary finite list sizes and includes duplicate public keys because no distinctness assumption is used in the proof.

The theorem `release_equal` covers both query constructors. For a public key the release applies the public join and wraps its output in a present result. For a private key the release is absent in both worlds by definition. The new observation includes the release decision and output, so equality holds for the approved observation. No proof here permits releasing a private join merely because its projected columns are public.

Consider left row one with public key two and private key seven. Right row two has public key two. In world A its private key is seven and in world B it is nine. The public join returns pair one, two in both worlds. The private join returns the pair only in A. The proof `equality_leaks` is this direct computation. The dataset also includes a case where one of several output pairs disappears, showing that observing whether the result is merely nonempty would miss a multiplicity difference.

# Trace a conservative rejection

Take one left row and one right row. Their private keys are both seven in world A and both nine in world B. The private join returns exactly the same identifier pair in those two worlds. The static policy still denies it, since it reasons over all private choices allowed by the schema. The theorem `stable_block` shows equal outputs on those two inputs and a denied release for the illustrative world. This is an example of a conservative block relative to paired observations, not an assertion of global safety for the private query.

Some blocks reflect an invariant stronger than accidental equality. If the right table is known empty, all inner joins are empty, even with private keys. The Lean theorem `empty_side` proves that result for any left table and both key choices. A sound enhancement could permit this case when a public constraint establishes emptiness. A label rule that has no access to that constraint is right to be cautious. It would be unsound to approve a report based only on empirical agreement of one pair of worlds.

The five labeled comparisons are empty, uniform equality, disjoint keys, equality change and multiplicity change. In all five the public fields of each world pair are the same. In the disjoint case the private query has no matches in both worlds. An input manifest distinguishes these test cases so an absent result row cannot accidentally remove a query from the denominator. Three private queries are paired-equal and blocked. Two private queries change the output and are blocked. Every public query is paired-equal and allowed. Thus the two implementation runs establish eight paired-equal requests and three observed blocks among those eight. These are deterministic corpus counts, not a probability that a blocked production report would be safe.

# Run two implementations and read the evidence

Run `bash code/check.sh`. It builds Rust with pinned compiler 1.85.1, checks allow and deny decisions and verifies that an unknown key is rejected. The [Rust evaluator](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21F-can-privacy-policies-follow-derived-data/code/query.rs) reads the same rows as the [SQLite query](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21F-can-privacy-policies-follow-derived-data/code/join.sql) and enumerates matching pairs without relying on SQL. Both computations produce an ordered CSV. The check compares it byte for byte after normalizing line endings and runs an independent summary against [the scenario labels](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21F-can-privacy-policies-follow-derived-data/data/scenarios.csv). The SQL input schema validates row identities as a key within each scenario, world and table.

The archived [matches](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21F-can-privacy-policies-follow-derived-data/evidence/matches.csv) are internal synthetic outputs. The [decisions](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21F-can-privacy-policies-follow-derived-data/evidence/decisions.csv) record every assessed query even if the answer is empty. The checks establish equality of implementations on these fixtures. The [Lean library](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21F-can-privacy-policies-follow-derived-data/lean/JoinPolicy.lean) formalizes the list model, public projection, policy and release observation. It does not model SQLite's query planner, database integrity outside the fixture schema, execution timing, SQL NULL or the Rust parser. The proof is appropriate for total equality over fixed natural values and the executable fixtures check numeric non-NULL keys in that intended domain.

# Exercises and worked solutions

**Find the leaked relation.** Trace the one-row equality example with private right key seven and then nine. The public matches stay constant and the private pair disappears. Run both implementations on the included equality scenario. The Lean proof `equality_leaks` shows the concrete outputs differ even though the public identifiers are unchanged. The public equality result follows from `allowed_join_equal` under the two visible-table equalities.

**Distinguish safe on a pair from universally safe.** In the uniform equality example the same pair appears in both worlds, so the test labels its output paired-equal. The rule still denies it. `stable_block` gives the exact example and `release_equal` explains why the denied observation stays equal. A third world with a different right key could separate the private outputs. The SQL and Rust audit retain those paired-equal and changing cases separately.

**Use a new premise.** Assume publicly that the right input is empty. No pair is produced regardless of hidden keys. `empty_side` proves this by induction on the left list using `pairs_empty`. The fixture empty has no right rows and both lab implementations check it. To improve static acceptance, add a rule that takes verified emptiness as a premise. A heuristic that infers emptiness merely from a prior run is insufficient, since the next right table may contain a matching row.

# Research question and references

Does a schema-aware checker using public emptiness or public disjointness certificates reduce observed blocks without admitting a changing report? Generate paired worlds with both certified and uncertified table constraints, hold out a family with duplicates, and compare decisions against a complete bounded relational oracle. An allowed request whose outputs differ under equal public inputs is a falsifying result. Measure the coverage improvement with the same workload and distinguish observed agreement from proven invariants. A further experiment must state whether timing, SQL NULL and outer-join effects enter the observer before applying the result to production query languages.

Dennis Volpano, Geoffrey Smith and Cynthia Irvine, [A Sound Type System for Secure Flow Analysis](https://faculty.nps.edu/irvine/Publications/Publications1996/SoundTypeSys_JCS96.pdf), Journal of Computer Security 4, 1996. Those rules motivate treating control-dependent output membership like a value dependency. The [SQLite SELECT reference](https://sqlite.org/lang_select.html) documents the executable join semantics. The [Lean 4.19 reference](https://lean-lang.org/doc/reference/4.19.0/) documents the checker. Sources consulted 2 January 2027. This volume uses a two-constructor query language on synthetic data, with versions and observed results retained in the build evidence.
