namespace Compile

inductive Expr where
  | lit : Nat → Expr
  | add : Expr → Expr → Expr

inductive Insn where
  | push : Nat → Insn
  | add : Insn

def eval : Expr → Nat
  | .lit n => n
  | .add l r => eval l + eval r

def run : List Insn → List Nat → Option (List Nat)
  | [], s => some s
  | .push n :: rest, s => run rest (n :: s)
  | .add :: rest, r :: l :: s => run rest ((l+r) :: s)
  | .add :: _, _ => none

def emit : Expr → List Insn → List Insn
  | .lit n, tail => .push n :: tail
  | .add l r, tail => emit l (emit r (.add :: tail))

theorem simulation (e : Expr) (tail : List Insn) (s : List Nat) :
    run (emit e tail) s = run tail (eval e :: s) := by
  induction e generalizing tail s with
  | lit n => rfl
  | add l r hl hr =>
      simp only [emit, hl, hr, run, eval]

theorem correct (e : Expr) : run (emit e []) [] = some [eval e] :=
  simulation e [] []

theorem bad_stack : run [.add] [0] = none := rfl
theorem worked_example : run (emit (.add (.lit 2) (.lit 7)) []) [11] = some [9, 11] :=
  rfl

#print axioms simulation
#print axioms correct
#print axioms bad_stack
#print axioms worked_example

end Compile
