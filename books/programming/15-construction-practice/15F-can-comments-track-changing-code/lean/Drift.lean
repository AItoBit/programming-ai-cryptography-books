import Std

namespace DocumentationDrift

def clamp (value lower upper : Nat) : Nat := max lower (min upper value)

def mutated (value lower upper : Nat) : Nat := max lower (min (upper - 1) value)

theorem above_upper (v l u : Nat) (ordered : l ≤ u) (above : u ≤ v) :
    clamp v l u = u := by
  simp [clamp, Nat.min_eq_left above, Nat.max_eq_right ordered]

theorem singleton_interval (value boundary : Nat) :
    clamp value boundary boundary = boundary := by
  unfold clamp
  exact Nat.max_eq_left (Nat.min_le_left ..)

def alert (expected observed : String) : Bool := decide (expected ≠ observed)

theorem alert_spec (expected observed : String) :
    alert expected observed = true ↔ expected ≠ observed := by
  simp [alert]

structure Counts where
  tp : Nat
  fp : Nat
  fn : Nat
  tn : Nat
  deriving DecidableEq

def measure (reading signal : Bool) : Counts :=
  match reading, signal with
  | true, true => ⟨1, 0, 0, 0⟩
  | false, true => ⟨0, 1, 0, 0⟩
  | true, false => ⟨0, 0, 1, 0⟩
  | false, false => ⟨0, 0, 0, 1⟩

def add (a b : Counts) : Counts := ⟨a.tp + b.tp, a.fp + b.fp, a.fn + b.fn, a.tn + b.tn⟩

def total (a : Counts) := a.tp + a.fp + a.fn + a.tn

theorem one_case (r a : Bool) : total (measure r a) = 1 := by cases r <;> cases a <;> rfl

theorem total_add (a b : Counts) : total (add a b) = total a + total b := by
  simp [total, add] <;> omega

def tally : List (Bool × Bool) → Counts
  | [] => ⟨0, 0, 0, 0⟩
  | (r, a) :: xs => add (measure r a) (tally xs)

theorem every_case_counted (results : List (Bool × Bool)) :
    total (tally results) = results.length := by
  induction results with
  | nil => rfl
  | cons pair rest ih =>
    rcases pair with ⟨r, a⟩
    simp [tally, total_add, one_case, ih, Nat.add_comm]

theorem upper_witness : clamp 8 1 3 = 3 ∧ mutated 8 1 3 = 2 := by decide

theorem hidden_claim :
    alert "3" "3" = false ∧ clamp 2 2 2 = 2 ∧ alert "reject" "2" = true := by decide

def decimalDigits (digits : List Nat) : Nat :=
  digits.foldl (fun value digit => 10 * value + digit) 0

theorem presentation_witness :
    alert "03" "3" = true ∧ decimalDigits [0, 3] = decimalDigits [3] := by decide

theorem complete_tally :
    tally [(false,false),(true,true),(false,false),(true,false),
      (true,true),(false,true),(false,false)] = ⟨2,1,1,3⟩ := by decide

#print axioms above_upper
#print axioms singleton_interval
#print axioms alert_spec
#print axioms one_case
#print axioms total_add
#print axioms every_case_counted
#print axioms upper_witness
#print axioms hidden_claim
#print axioms presentation_witness
#print axioms complete_tally

end DocumentationDrift
