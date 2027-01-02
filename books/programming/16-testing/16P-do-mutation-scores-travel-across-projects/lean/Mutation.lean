import Std

namespace MutationStudy

def leap (year : Nat) : Bool :=
  (year % 4 == 0) && (!(year % 100 == 0) || (year % 400 == 0))

def reorderedLeap (year : Nat) : Bool :=
  (!(year % 100 == 0) || (year % 400 == 0)) && (year % 4 == 0)

def naiveLeap (year : Nat) : Bool := year % 4 == 0

theorem calendar_equivalent (year : Nat) : leap year = reorderedLeap year := by
  simp [leap, reorderedLeap, Bool.and_comm]

theorem text_equivalent (runs : Nat) : runs + 0 = runs := Nat.add_zero _

theorem century_witness : leap 1900 = false ∧ naiveLeap 1900 = true ∧
    leap 2000 = naiveLeap 2000 := by decide

def runs (changes : List Bool) (nonempty : Bool) : Nat :=
  changes.count true + if nonempty then 1 else 0

def missingHead (changes : List Bool) : Nat := changes.count true

theorem text_witness : runs [] false = missingHead [] ∧
    runs [] true ≠ missingHead [] := by decide

def killed (differed : List Bool) : Bool := differed.any id

theorem nested_budget (early later : List Bool) (previous : killed early = true) :
    killed (early ++ later) = true := by
  simp [killed, List.any_append, killed] at previous ⊢
  simp [previous]

theorem finite_score : 3 * 2 > 1 * 4 ∧ 3 < 4 ∧ 1 < 2 := by decide

#print axioms calendar_equivalent
#print axioms text_equivalent
#print axioms century_witness
#print axioms text_witness
#print axioms nested_budget
#print axioms finite_score

end MutationStudy
