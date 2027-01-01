import Lean
namespace Translation

def limit : Int := 1000000
def bounded (x : Int) : Option Int :=
  if -limit ≤ x ∧ x ≤ limit then some x else none

inductive Op where | add | sub | mul
def applyOp : Op → Int → Int → Int
  | .add, a, b => a + b
  | .sub, a, b => a - b
  | .mul, a, b => a * b

inductive Expr where
  | lit (n : Int)
  | input
  | bin (op : Op) (left right : Expr)

def eval : Expr → Int → Option Int
  | .lit n, _ => bounded n
  | .input, x => bounded x
  | .bin op a b, x => do
      let l ← eval a x
      let r ← eval b x
      bounded (applyOp op l r)

inductive Instr where
  | push (n : Int)
  | load
  | bin (op : Op)

def compile : Expr → List Instr → List Instr
  | .lit n, k => .push n :: k
  | .input, k => .load :: k
  | .bin op a b, k => compile a (compile b (.bin op :: k))

def execute : List Instr → Int → List Int → Option (List Int)
  | [], _, stack => some stack
  | .push n :: k, x, stack => do
      let v ← bounded n
      execute k x (v :: stack)
  | .load :: k, x, stack => do
      let v ← bounded x
      execute k x (v :: stack)
  | .bin op :: k, x, r :: l :: stack => do
      let v ← bounded (applyOp op l r)
      execute k x (v :: stack)
  | .bin _ :: _, _, _ => none

theorem compile_correct (e : Expr) (k : List Instr) (x : Int) (stack : List Int) :
    execute (compile e k) x stack = (do
      let v ← eval e x
      execute k x (v :: stack)) := by
  induction e generalizing k stack with
  | lit n => rfl
  | input => rfl
  | bin op a b ia ib =>
    rw [compile, ia]
    cases ha : eval a x with
    | none => simp [eval, ha]
    | some l =>
      change execute (compile b (.bin op :: k)) x (l :: stack) = _
      rw [ib]
      cases hb : eval b x <;> simp [eval, ha, hb, execute]

theorem bound_characterization (v : Int) :
    bounded v = some v ↔ -limit ≤ v ∧ v ≤ limit := by
  by_cases h : -limit ≤ v ∧ v ≤ limit <;> simp [bounded, h]

theorem magnitude (a b : Int) (ha : a.natAbs ≤ 1000000) (hb : b.natAbs ≤ 1000000) :
    (a * b).natAbs ≤ 1000000000000 := by
  rw [Int.natAbs_mul]
  exact Nat.mul_le_mul ha hb

theorem subtraction_witness : eval (.bin .sub (.lit 9) .input) 6 = some 3 := by decide
theorem rejected_middle : eval (.bin .sub (.bin .add (.lit 1000000) (.lit 1)) (.lit 1)) 0 = none := by decide
theorem square_limit : eval (.bin .mul .input .input) 1000 = some 1000000 := by decide

#print axioms compile_correct
#print axioms bound_characterization
#print axioms magnitude
#print axioms subtraction_witness
#print axioms rejected_middle
#print axioms square_limit

end Translation
