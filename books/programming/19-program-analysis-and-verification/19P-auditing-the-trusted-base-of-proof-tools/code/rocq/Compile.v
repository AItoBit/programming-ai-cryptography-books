From Stdlib Require Import Lists.List.
Import ListNotations.

Inductive expr := Lit (n : nat) | Add (left right : expr).
Inductive insn := Push (n : nat) | AddI.

Fixpoint eval e :=
  match e with
  | Lit n => n
  | Add l r => eval l + eval r
  end.

Fixpoint run (p : list insn) (s : list nat) : option (list nat) :=
  match p with
  | [] => Some s
  | Push n :: tail => run tail (n :: s)
  | AddI :: tail =>
      match s with
      | r :: l :: rest => run tail ((l + r) :: rest)
      | _ => None
      end
  end.

Fixpoint emit (e : expr) (tail : list insn) : list insn :=
  match e with
  | Lit n => Push n :: tail
  | Add l r => emit l (emit r (AddI :: tail))
  end.

Theorem simulation : forall e tail s, run (emit e tail) s = run tail (eval e :: s).
Proof.
  induction e as [n | l IHl r IHr]; intros tail s.
  - reflexivity.
  - cbn [emit]. rewrite IHl, IHr. reflexivity.
Qed.

Corollary correct : forall e, run (emit e []) [] = Some [eval e].
Proof. intro e. exact (simulation e [] []). Qed.

Example bad_stack : run [AddI] [0] = None.
Proof. reflexivity. Qed.

Example worked_example : run (emit (Add (Lit 2) (Lit 7)) []) [11] = Some [9; 11].
Proof. reflexivity. Qed.

Print Assumptions simulation.
Print Assumptions correct.
Print Assumptions bad_stack.
Print Assumptions worked_example.
