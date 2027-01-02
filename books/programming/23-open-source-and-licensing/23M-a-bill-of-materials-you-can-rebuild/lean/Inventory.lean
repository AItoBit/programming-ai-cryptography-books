import Std

namespace Inventory

inductive Declaration where
  | mit | apache | unsupported
  deriving DecidableEq

inductive Decision where
  | declared | missing | legacy | unsupported
  deriving DecidableEq

def classify (value : Option Declaration) (legacy : Bool) : Decision :=
  match value with
  | some .mit | some .apache => .declared
  | some .unsupported => .unsupported
  | none => if legacy then .legacy else .missing

def review (decision : Decision) : Bool := decide (decision ≠ .declared)

theorem missing_requires_review (legacy : Bool) : review (classify none legacy) = true := by
  cases legacy <;> decide

def audit : List Decision → Nat × Nat
  | [] => (0, 0)
  | head :: tail =>
    let count := audit tail
    if review head then (count.1, count.2 + 1) else (count.1 + 1, count.2)

theorem audit_conserves (rows : List Decision) :
    (audit rows).1 + (audit rows).2 = rows.length := by
  induction rows with
  | nil => decide
  | cons h t ih =>
    simp only [audit, List.length_cons]
    split <;> simp <;> omega

theorem fixture_npm : audit [.declared, .missing, .declared, .unsupported] = (2, 2) := by decide
theorem fixture_python : audit [.legacy, .declared, .missing] = (1, 2) := by decide

def identities (x y : String × String) : Bool := decide (x = y)

theorem nested_distinct :
    identities ("npm", "node_modules/chime") ("npm", "node_modules/board/node_modules/chime") = false := by decide

theorem unsupported_requires_review : review (classify (some .unsupported) false) = true := by decide

#print axioms missing_requires_review
#print axioms audit_conserves
#print axioms fixture_npm
#print axioms fixture_python
#print axioms nested_distinct
#print axioms unsupported_requires_review
end Inventory
