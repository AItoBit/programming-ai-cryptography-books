import Lean
namespace Invoice

structure Item where
  quantity : Nat
  cents : Nat

def gross : List Item → Nat
  | [] => 0
  | x :: xs => x.quantity * x.cents + gross xs

def percent (amount bp : Nat) : Nat := (amount * bp + 5000) / 10000

def legacy (lines : List Item) (d t : Nat) : Nat :=
  let g := gross lines
  let cut := (g * d + 5000) / 10000
  g - cut + ((g - cut) * t + 5000) / 10000

def refactored (lines : List Item) (d t : Nat) : Nat :=
  let g := gross lines
  let net := g - percent g d
  net + percent net t

theorem totals_preserved (lines : List Item) (d t : Nat) :
    legacy lines d t = refactored lines d t := rfl

theorem gross_append (a b : List Item) : gross (a ++ b) = gross a + gross b := by
  induction a with
  | nil => simp [gross]
  | cons x xs ih => simp [gross, ih, Nat.add_assoc]

theorem bounded_discount (amount bp : Nat) (h : bp ≤ 10000) : percent amount bp ≤ amount := by
  have hprod := Nat.mul_le_mul_left amount h
  have hround : (amount * bp + 5000) / 10000 < amount + 1 := by
    apply (Nat.div_lt_iff_lt_mul (by decide : 0 < 10000)).2
    omega
  unfold percent
  omega

theorem exact_half : percent 1 5000 = 1 := by decide
theorem aggregate_rounding_differs : percent 2 5000 ≠ percent 1 5000 + percent 1 5000 := by decide
theorem empty_total : refactored [] 5000 5000 = 0 := by decide
theorem full_discount : refactored [⟨7,520⟩] 10000 2500 = 0 := by decide

#print axioms totals_preserved
#print axioms gross_append
#print axioms bounded_discount
#print axioms exact_half
#print axioms aggregate_rounding_differs
#print axioms empty_total
#print axioms full_discount

end Invoice
