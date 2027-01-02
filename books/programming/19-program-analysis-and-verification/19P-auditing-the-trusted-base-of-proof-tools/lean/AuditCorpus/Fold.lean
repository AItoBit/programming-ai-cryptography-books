namespace Fold

inductive Expr where
  | lit : Nat → Expr
  | var : Expr
  | add : Expr → Expr → Expr

def eval (env : Nat) : Expr → Nat
  | .lit n => n
  | .var => env
  | .add a b => eval env a + eval env b

def addZero (a : Expr) : Expr → Expr
  | .lit 0 => a
  | b => .add a b

theorem preserves (env : Nat) (a b : Expr) :
    eval env (addZero a b) = eval env (.add a b) := by
  cases b with
  | var => rfl
  | add l r => rfl
  | lit n => cases n <;> simp [addZero, eval]

theorem example_case : eval 5 (addZero .var (.lit 0)) = 5 := rfl

theorem nonzero_counterexample : eval 5 .var ≠ eval 5 (.add .var (.lit 1)) := by
  decide

#print axioms nonzero_counterexample
#print axioms preserves
#print axioms example_case

end Fold
