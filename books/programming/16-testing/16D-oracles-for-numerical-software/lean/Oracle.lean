import Std

namespace RoundingOracle

def rounded (k : Nat) : Nat :=
  (k + 8) / 16 - (if k % 32 = 8 then 1 else 0)

def truncated (k : Nat) : Nat := k / 16

theorem two_ulp (k : Nat) : rounded (k + 32) = rounded k + 2 := by
  have parity : (k + 32) % 32 = k % 32 := by omega
  by_cases h : k % 32 = 8 <;> simp [rounded, parity, h] <;> omega

theorem truncated_translates (k : Nat) :
    truncated (k + 32) = truncated k + 2 := by
  unfold truncated
  omega

theorem ties_and_neighbors :
    rounded 7 = 0 ∧ rounded 8 = 0 ∧ rounded 9 = 1 ∧ rounded 24 = 2 := by decide

theorem one_ulp_false_alarm : rounded 24 ≠ rounded 8 + 1 := by decide
theorem shifted_even_tie : rounded 40 = rounded 8 + 2 := two_ulp 8

theorem missed_truncation : truncated 9 ≠ rounded 9 ∧
    truncated 41 = truncated 9 + 2 := by decide

def spike (k : Nat) : Nat := if k = 24 then rounded k + 1 else rounded k

theorem detected_spike : spike 24 ≠ rounded 24 ∧
    spike 56 ≠ spike 24 + 2 := by decide

#print axioms two_ulp
#print axioms truncated_translates
#print axioms ties_and_neighbors
#print axioms one_ulp_false_alarm
#print axioms shifted_even_tie
#print axioms missed_truncation
#print axioms detected_spike

end RoundingOracle
