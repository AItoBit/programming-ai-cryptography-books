namespace Boundary

def price (threshold cents qty : Nat) : Nat :=
  if threshold ≤ qty then cents * qty - (cents * qty / 10) else cents * qty

def localQuote (base : Option Nat) (qty : Nat) : Option Nat :=
  base.map (fun cents => price 3 cents qty)

def remoteQuote (available : Bool) (base : Option Nat) (qty : Nat) : Option Nat :=
  if available then base.map (fun cents => price 3 cents qty) else none

theorem available_equivalent (base : Option Nat) (qty : Nat) :
    remoteQuote true base qty = localQuote base qty := rfl

theorem unavailable_fails (base : Option Nat) (qty : Nat) :
    remoteQuote false base qty = none := rfl

theorem never_above_subtotal (t cents qty : Nat) : price t cents qty ≤ cents * qty := by
  unfold price
  split
  · exact Nat.sub_le _ _
  · exact Nat.le_refl _

theorem threshold_witness : price 3 125 3 = 338 ∧ price 4 125 3 = 375 := by decide
theorem threshold_control : price 3 125 4 = 450 ∧ price 4 125 4 = 450 := by decide
theorem missing_item : localQuote none 3 = none ∧ remoteQuote true none 3 = none := by decide

#print axioms available_equivalent
#print axioms unavailable_fails
#print axioms never_above_subtotal
#print axioms threshold_witness
#print axioms threshold_control
#print axioms missing_item

end Boundary
