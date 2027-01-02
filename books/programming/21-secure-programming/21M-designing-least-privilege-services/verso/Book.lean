import VersoManual
open Verso.Genre Manual

#doc (Manual) "Designing Least-Privilege Services" =>
%%%
authors := ["AItoBit"]
%%%

# Deny a write and prove the store stayed put

A local document service gives viewers access to public material and lets editors update their own documents. An administrator can manage the documents in this small space. Suppose a viewer submits an update to a public document. It is easy to check that the reply says denied. It is harder to establish that the request did not change the store, write to a secondary channel, or return part of the document. A good authorization test checks the state and the response together.

This project builds a Go service with a Rego policy evaluated by Open Policy Agent. The service controls the state transition. Rego decides whether that operation is allowed for an actor and the actual document metadata. The operator starts an in-memory local demonstration with a fixed session identity, and sends one JSON request per input line. That local interface has no network listener or remote account system. The launch operator is trusted to choose the session. Inside each request, an attempt to supply an actor is rejected by the envelope parser.

Prerequisites are Go structs, JSON and a working knowledge of Boolean logic. The walkthrough starts with the policy table and reconstructs it in Rego. It then couples the decision to the same state that is about to change. Tests cover the declared authorization matrix, effects of denial, invalid input and a small concurrent scenario. A Lean library formalizes the abstract transitions.

# Define permissions as operations over resources

A document has an identifier, an owner, a public flag and a body. The service admits read, update and delete. The update changes only the body. There is no create, transfer of ownership or switch of visibility in this edition. That separation reduces the authority of an actor who can update content. An editor who may edit a private body cannot make that document public through an update.

The rule for known actors and existing metadata branches along three paths. A viewer can read public documents. An editor can also read public documents, plus read, update or delete documents they own. An administrator can perform those three supported actions for any existing document. Unrecognized roles have no grants. An unknown action is also denied, even for an administrator. Administrator authority in this project is an explicit list of verbs.

Take a private document owned by Alice. Alice in an editor session can update it. Bob in an editor session cannot. A viewer cannot read it even when their session identifier matches the owner. The role is part of the rule, rather than an incidental owner check. Change that document to public and its read availability expands. Its update and delete permissions stay with its editor owner and administrator. Interpreting visibility as a universal grant would make an update authorization depend on a field whose intended meaning is read access.

The [role matrix](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21M-designing-least-privilege-services/data/decisions.csv) exhausts five actor contexts over public and private resources and the three verbs. It includes an owner editor and an unrelated editor separately. The unknown role and a viewer attempt are ordinary negative rows, not exceptional control flow. Results are recorded with complete cases so a review can ask where a new role belongs before editing any rule.

# Put authoritative attributes on the right side of the boundary

The request provides the target identifier, a verb and for an update a new body. It does not provide an effective owner, visibility flag or role. The service obtains owner and visibility from its store. It receives the actor from the session, not from a claim nested in the request. The policy input assembled by Go contains only actor, trusted metadata and action. It does not send the body to the evaluator.

Trace a request to delete Alice's private document from Bob's editor session. The lookup provides the real owner Alice and public false. Rego sees that Bob is a known actor. The public read rule fails for a delete. The ownership rule fails because Bob is not Alice. The admin rule fails because Bob is an editor. The default decision is false. Go returns a reply with no body and does not change any key in the document store. Compare this with a variant that obtains owner from the client. In that variant, supplying Bob as owner could authorize the wrong action. The authoritative attribute source is an invariant, not merely a convention in sample input.

The same false reply is used for missing resources and denials. This reduces what the result alone reveals about existence. It does not establish timing indistinguishability. For example, a request for a missing resource returns without invoking OPA and may therefore take a different amount of time. Quantifying or hiding the distinction would require a different interface contract and measurements that this laboratory does not collect.

The starting identity is a trusted local launch choice. A process user who can start the demo can also choose its role and actor. The service is not an authentication protocol or an operating-system sandbox. A production network service would have to establish the session identity using a configured identity source before calling the policy layer. That part is deliberately separated from the document-transition problem.

# Make default denial executable

The [Rego file](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21M-designing-least-privilege-services/policy/documents.rego) declares a default false for the allow value. Helpers test that actor fields and stored metadata meet the expected shape. The three allow rules express the permissions in the role table. Testing the policy in OPA verifies the actual Rego semantics, including missing and unknown values.

The [Go implementation](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21M-designing-least-privilege-services/code/service.go) sends a structured document to the OPA evaluator. It invokes a chosen executable directly and passes the query and flags as separate arguments. It interprets a single explicitly Boolean result. A missing value, unexpected shape, non-Boolean value, process error or timeout fails closed. This boundary is important because a default in policy text does not help when that policy was never loaded. Go must also interpret a failed or missing decision as denial.

A checked authorization is useful only if it applies to the state being changed. Go locks the in-memory map before lookup and holds the lock through the decision and possible mutation. All requests and snapshots use the same lock. In the local model this serializes decisions with respect to owner, visibility and existence. An external database version would require a transaction or a version-conditioned write. Releasing the lock between lookup and mutation without another validation would allow the checked document state and the applied state to diverge.

A coarse lock has a cost. Every OPA process invocation holds up unrelated requests to the same service. A serialized request performs a constant number of ordinary expected-cost map operations and an evaluator call. This includes process startup and policy evaluation, which dominate the tiny document state transition on many systems. A snapshot used in tests copies every map entry. There is no claim that the example is a throughput design. A deployment can reuse a prepared policy evaluator or adopt transaction-friendly state storage while preserving the same fail-closed contract.

# Prove state preservation in a smaller model

The [Lean library](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21M-designing-least-privilege-services/lean/Policy.lean) models one document lookup as an option. The role, actor, visibility and action determine the Boolean decision. A transition may update the body, delete the optional record or return it unchanged. Model identities are natural numbers, representing equality of actor and owner. The executable service uses string equality for the analogous comparison. The model has no JSON parser, subprocess or scheduling semantics.

The theorem `denied_keeps` assumes the decision is false for this document and proves exact equality of the before and after state. Unfold the transition. The false branch returns the old document directly. This argument holds independently of the supplied replacement body. The theorem `read_keeps` covers a different property. Case split on absence and presence and then on the decision. A successful read and a denied read both preserve the state.

The theorem `nonowner_update` supplies a concrete way the denial premise is satisfied. An editor's update requires equal owner identity. A different actor cannot satisfy the rule and a public flag alone licenses only a read. The theorem `unknown_default` covers all actions for an unrecognized role. The two viewer examples show how visibility controls read access without changing the role. The model also checks that keeping an absent record is the only transition when the target is missing.

These statements use the definition of the policy written in Lean. Rego does not execute Lean, and the Go mutex is not part of the theorem. Instead, the same cases are run through OPA and compared against a separately authored permission table. The executable Go tests compare before and after maps, including unrelated documents. This provides evidence for the correspondence and is stronger than checking only a denied Boolean. It is not a whole-system proof of process isolation.

# Walk the laboratory from input to state

Run `bash code/check.sh` from the volume directory. It obtains the pinned OPA release and compares the artifact to the release's checksum. It runs `opa check --strict` and the Rego test module. The Go tests exercise each fixture entry against the real OPA process using a fresh initial map. They check not only the reply, but also the complete store after the operation. An approved read must leave the store unchanged, an approved update must preserve immutable metadata, and an approved delete must remove only its intended document.

The test suite also provokes a missing evaluator, a missing policy file and a process that returns malformed output. All return denials and preserve the store. It tests invalid envelopes that try to set an actor or contain multiple JSON records where one was expected. A bounded scanner rejects oversized input. The Go race detector runs a small concurrent test in which a legitimate owner update and six denied requests compete. The final body must be the approved value. This complements the rule-level tests by observing the implementation under scheduling variation.

To see the local interface directly, start the executable with actor Bob and role viewer. Send one JSON request per line with fields `id` and `action`. Use `private` and `read` for the first line and `public` and `read` for the second. The first reply has an allowed value of false and no body. The second carries the public body. The check script runs those two requests, builds the exact program and compares the result against [the checked expected output](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21M-designing-least-privilege-services/data/viewer-expected.jsonl). The Go and OPA versions and test results are in [the runtime evidence](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/21-secure-programming/21M-designing-least-privilege-services/evidence/runtime.log).

A small matrix catches drift in clearly stated behavior. It is finite. It cannot cover a new document schema, roles chosen by an external identity provider, cross-tenant operations or replicated store semantics. Treat any change to what is observable, which attributes are trusted or when state is read as a request to extend the matrix and revisit the formal transition premises.

# Exercises

Trace an unrelated editor's attempt to update a public document. Explain why the public flag does not grant the update. Then change the request to read and predict the output without changing state.

Find an input that passes the actor role check but still must be refused. Explain how to verify that no partial state change occurred. Consider both an undefined action and a broken evaluator.

Test the concurrency requirement by placing an approved update between denied updates. State the invariant for the final store and identify one architectural change that would invalidate the mutex argument.

# Worked solutions

For Bob's unrelated editor update, the public rule requires the read action. The owner rule requires Bob to equal the owner and does not apply. The administrator rule requires administrator status. The result is false. The Lean theorem `nonowner_update` proves the model statement for every visibility flag given the inequality premise. Change the action to read and the public rule applies. A read returns the document body and does not write the store, as formalized by `read_keeps`. The matrix tests run both cases with real Rego and compare state.

An administrator requesting `copy` is a recognized actor running an unsupported action. All allowed branches require a documented verb, and `admin_cannot_use_unknown` checks the corresponding model outcome. For an evaluator error, Go converts the failure into a closed denial before entering the switch that commits changes. Copy the store before the request and compare all entries after it. Verify that the reply has no body. The executable suite does this for each broken evaluator scenario alongside missing-resource and invalid-action checks. In the model the premise for `denied_keeps` is the false decision, regardless of how the service derived it.

The final state in the concurrency exercise must contain exactly the authorized replacement body, with its original metadata. The relative ordering of denied requests does not matter because none changes the state. The race test makes the approved and denied operations concurrent, and the mutex applies around the full policy-decision-to-mutation interval. If a separate process updates the document database without taking the same lock, then this in-memory serial reasoning no longer applies. A new architecture would need to include an authorization transaction or use versions to verify that the checked owner and visibility still hold when mutating the record.

# Ask a question that can falsify the architecture

Can a version-conditioned implementation avoid holding the lock during evaluation while preserving the same document traces? A candidate algorithm copies metadata and version, calls the evaluator, then updates only if the version has not changed. A counterexample would demonstrate an accepted mutation after a disqualifying ownership or visibility change. Compare implementations with the same declared rule table and a deterministic set of interleavings. Include deletion and recreation with a reused identifier, which can expose a version reuse error. Measure latency separately from trace equivalence. A faster evaluator or narrower lock is useful only if the tested histories still preserve the policy decision's premises.

# Primary references

Jerome Saltzer and Michael Schroeder, [The Protection of Information in Computer Systems](https://web.mit.edu/Saltzer/www/publications/protection/), Proceedings of the IEEE 63, 1975. The least-privilege and complete-mediation principles motivate exposing only the rights needed for each action and checking each operation at the point of use.

Open Policy Agent, [policy language](https://www.openpolicyagent.org/docs/policy-language), [policy testing](https://www.openpolicyagent.org/docs/policy-testing) and [v1.4.2 release](https://github.com/open-policy-agent/opa/releases/tag/v1.4.2). Go documents [CommandContext](https://pkg.go.dev/os/exec#CommandContext) for subprocess cancellation. The [Lean 4.19 reference](https://lean-lang.org/doc/reference/4.19.0/) covers the theorem checker. Sources consulted on 2 January 2027. The tests record the actual runtime versions.
