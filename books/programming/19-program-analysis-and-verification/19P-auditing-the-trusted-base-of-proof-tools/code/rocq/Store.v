From Stdlib Require Import Arith.PeanoNat.

Definition write (mem : nat -> nat) (slot value query : nat) :=
  if Nat.eq_dec slot query then value else mem query.

Theorem shadow : forall mem slot a b query,
  write (write mem slot a) slot b query = write mem slot b query.
Proof. intros; unfold write; destruct (Nat.eq_dec slot query); reflexivity. Qed.

Theorem distinct : forall mem p q a b, p <> q ->
  write (write mem p a) q b p = a.
Proof.
  intros mem p q a b different; unfold write.
  destruct (Nat.eq_dec q p) as [same | other].
  - exfalso. apply different. symmetry. exact same.
  - destruct (Nat.eq_dec p p) as [same | impossible].
    + reflexivity.
    + contradiction.
Qed.

Example worked_example : write (write (fun _ => 0) 3 1) 4 2 3 = 1.
Proof. reflexivity. Qed.

Print Assumptions shadow.
Print Assumptions distinct.
Print Assumptions worked_example.
