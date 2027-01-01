import Lean.Elab.Tactic.Omega

namespace Adaptive

abbrev Row := Nat × List Nat
abbrev Columns := List Nat × List (List Nat)

def toColumns (xs : List Row) : Columns := (xs.map Prod.fst,xs.map Prod.snd)
def toRows (cols : Columns) : List Row := cols.1.zip cols.2

theorem roundTrip (xs : List Row) : toRows (toColumns xs) = xs := by
  induction xs with
  | nil => rfl
  | cons r tail ih =>
    rcases r with ⟨k,v⟩
    simp [toColumns,toRows] at *
    rw [ih]

inductive Layout where
  | row (data : List Row)
  | column (data : Columns)

def observe : Layout → List Row
  | .row xs => xs
  | .column cols => toRows cols

def convert : Layout → Layout
  | .row xs => .column (toColumns xs)
  | .column cols => .row (toRows cols)

theorem conversionPreserves (current : Layout) : observe (convert current) = observe current := by
  cases current with
  | row => exact roundTrip _
  | column => rfl

def cost (overhead horizon perQuery : Nat) := overhead + horizon*perQuery

theorem threshold (overhead horizon slow fast saving : Nat) (diff : slow = fast+saving) :
    cost overhead horizon fast < cost 0 horizon slow ↔ overhead < horizon*saving := by
  subst slow
  simp only [cost,Nat.zero_add,Nat.mul_add]
  omega

theorem benefitMonotone (cost saved first second : Nat)
    (order : first ≤ second) (benefit : cost < first*saved) : cost < second*saved :=
  Nat.lt_of_lt_of_le benefit (Nat.mul_le_mul_right saved order)

theorem noSaving (overhead n static : Nat) :
    ¬ cost overhead n static < cost 0 n static := by simp [cost]

theorem measuredPlanExercise : cost 30 6 5 = cost 0 6 10 ∧ cost 30 7 5 < cost 0 7 10 := by decide

theorem preserveExercise :
    observe (convert (Layout.row [(3,[4,5]),(9,[2])])) = [(3,[4,5]),(9,[2])] := by
  exact conversionPreserves _

#print axioms roundTrip
#print axioms conversionPreserves
#print axioms threshold
#print axioms benefitMonotone
#print axioms noSaving
#print axioms measuredPlanExercise
#print axioms preserveExercise
end Adaptive
