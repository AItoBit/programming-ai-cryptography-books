Inductive expr : Type :=
| Lit : nat -> expr
| Var : expr
| Add : expr -> expr -> expr.

Fixpoint eval (env : nat) (e : expr) : nat :=
  match e with
  | Lit n => n
  | Var => env
  | Add a b => eval env a + eval env b
  end.

Definition add_zero (a b : expr) : expr :=
  match b with
  | Lit O => a
  | _ => Add a b
  end.

Theorem preserves : forall env a b, eval env (add_zero a b) = eval env (Add a b).
Proof.
  intros env a [n | | l r]; try reflexivity.
  destruct n; try reflexivity.
  simpl. induction (eval env a); simpl; congruence.
Qed.

Example worked_example : eval 5 (add_zero Var (Lit 0)) = 5.
Proof. reflexivity. Qed.

Example nonzero_counterexample : eval 5 Var <> eval 5 (Add Var (Lit 1)).
Proof. discriminate. Qed.

Print Assumptions nonzero_counterexample.
Print Assumptions preserves.
Print Assumptions worked_example.
