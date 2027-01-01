------------------------------- MODULE Recovery -------------------------------
EXTENDS Naturals, Sequences, FiniteSets

CONSTANT Generator
VARIABLES wf, phase, count, pending, live

vars == <<wf, phase, count, pending, live>>
Original == <<"stock", "payment", "notify">>
Extended == <<"stock", "payment", "audit", "notify">>
Workflows == {Original, Extended}
Effects == {"stock", "payment", "audit", "notify"}
Completed(w, n) == {w[i] : i \in 1..n}
Rev(w) == [i \in 1..Len(w) |-> w[Len(w) + 1 - i]]
Legacy == <<"notify", "payment", "stock">>
Allowed(effect) == effect \in live
PendingPlan ==
  IF Generator THEN Rev(SubSeq(wf, 1, count))
  ELSE SelectSeq(Legacy, Allowed)

Init ==
  /\ wf \in Workflows
  /\ phase = "run"
  /\ count = 0
  /\ pending = <<>>
  /\ live = {}

Apply ==
  /\ phase = "run"
  /\ count < Len(wf)
  /\ count' = count + 1
  /\ live' = live \cup {wf[count + 1]}
  /\ UNCHANGED <<wf, phase, pending>>

Interrupt ==
  /\ phase = "run"
  /\ phase' = "undo"
  /\ pending' = PendingPlan
  /\ UNCHANGED <<wf, count, live>>

Undo ==
  /\ phase = "undo"
  /\ Len(pending) > 0
  /\ Head(pending) \in live
  /\ live' = live \ {Head(pending)}
  /\ pending' = Tail(pending)
  /\ UNCHANGED <<wf, phase, count>>

Seal ==
  /\ phase = "run"
  /\ count = Len(wf)
  /\ phase' = "committed"
  /\ UNCHANGED <<wf, count, pending, live>>

FinishUndo ==
  /\ phase = "undo"
  /\ pending = <<>>
  /\ phase' = "aborted"
  /\ UNCHANGED <<wf, count, pending, live>>

Finish == phase \in {"committed", "aborted"} /\ UNCHANGED vars
Next == Apply \/ Interrupt \/ Undo \/ Seal \/ FinishUndo \/ Finish
Spec == Init /\ [][Next]_vars

TypeOK ==
  /\ wf \in Workflows
  /\ count \in 0..Len(wf)
  /\ phase \in {"run", "undo", "aborted", "committed"}
  /\ live \subseteq Completed(wf, count)
  /\ Len(pending) <= Len(wf)
  /\ \A i \in 1..Len(pending) : pending[i] \in Effects

Clean == phase = "aborted" => live = {}
AllCommitted == phase = "committed" => live = Completed(wf, Len(wf))
=============================================================================
