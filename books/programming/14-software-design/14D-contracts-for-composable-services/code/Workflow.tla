--------------------------- MODULE Workflow ---------------------------
EXTENDS Naturals

CONSTANTS Budget, ForceLast
ASSUME Budget \in Nat /\ Budget > 0 /\ ForceLast \in BOOLEAN

VARIABLES phase, tries, reserved, charged
vars == <<phase, tries, reserved, charged>>
Active == {"reserve", "charge"}
Terminal == {"done", "aborted"}

Init ==
  /\ phase = "reserve"
  /\ tries = 0
  /\ reserved = 0
  /\ charged = 0

Ack ==
  /\ phase \in Active
  /\ phase' = IF phase = "reserve" THEN "charge" ELSE "done"
  /\ tries' = 0
  /\ reserved' = IF phase = "reserve" THEN 1 ELSE reserved
  /\ charged' = IF phase = "charge" THEN 1 ELSE charged

Retry(applied) ==
  /\ phase \in Active
  /\ ~ForceLast \/ tries + 1 < Budget
  /\ tries' = tries + 1
  /\ phase' = IF tries + 1 = Budget THEN "aborted" ELSE phase
  /\ reserved' = IF applied /\ phase = "reserve" THEN 1 ELSE reserved
  /\ charged' = IF applied /\ phase = "charge" THEN 1 ELSE charged

Next == Ack \/ Retry(FALSE) \/ Retry(TRUE) \/ (phase \in Terminal /\ UNCHANGED vars)

Spec == Init /\ [][Next]_vars /\ WF_vars(Next)
Unfair == Init /\ [][Next]_vars

Safety ==
  /\ phase \in Active \cup Terminal
  /\ tries \in 0..Budget
  /\ phase \in Active => tries < Budget
  /\ reserved \in 0..1
  /\ charged \in 0..1
  /\ charged <= reserved
  /\ phase = "charge" => reserved = 1
  /\ phase = "done" => (reserved = 1 /\ charged = 1)

Terminates == <>(phase \in Terminal)
Completes == <>(phase = "done")

=============================================================================
