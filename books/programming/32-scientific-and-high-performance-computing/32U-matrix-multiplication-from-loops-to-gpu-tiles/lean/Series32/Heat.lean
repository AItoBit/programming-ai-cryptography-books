import Std
namespace Series32.Heat

/-- Numerator, with common denominator eight. All values on a common scale. -/
def step8 (c n s w e : Int) : Int := 4*c+n+s+w+e

theorem constant (v : Int) : step8 v v v v v = 8*v := by unfold step8; omega

/-- Apply also to the pointwise difference of two solutions. -/
theorem maximum_principle (a b c n s w e : Int)
    (hc : a ≤ c ∧ c ≤ b) (hn : a ≤ n ∧ n ≤ b) (hs : a ≤ s ∧ s ≤ b)
    (hw : a ≤ w ∧ w ≤ b) (he : a ≤ e ∧ e ≤ b) :
    8*a ≤ step8 c n s w e ∧ step8 c n s w e ≤ 8*b := by
  unfold step8
  omega

/-- First r ranks get one row more when N-1 = p*q + r. -/
theorem distribute (q r p : Nat) (h : r ≤ p) :
    r*(q+1) + (p-r)*q = p*q+r := by
  rw [Nat.mul_add, Nat.mul_one, Nat.add_right_comm, ← Nat.add_mul, Nat.add_sub_of_le h]

theorem final_time (m : Nat) :
    (m*m)*128 = 8*((4*m)*(4*m)) := by
  simp only [Nat.mul_assoc, Nat.mul_comm, Nat.mul_left_comm]
  <;> omega

def bytes (p steps n : Nat) := 2*(p-1)*steps*(n-1)*8
theorem payload : bytes 2 1024 128 = 2080768 ∧ bytes 4 1024 128 = 6242304 := by decide
end Series32.Heat
