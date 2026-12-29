import Std
namespace Series32.Communication

/-- Every interface has two directions. A check exchanges one row
and performs one reduction and broadcast on a tree of p-1 edges. -/
def sends (p k s : Nat) := 2*(p-1)*(k/s + 2*(k/8))
def bytes (p k row : Nat) := 2*(p-1)*((k+k/8)*row + 8*(k/8))
def updates (p k s m n : Nat) := k*m*n+(p-1)*k*(s-1)*n

theorem regroup (blocks depth row : Nat) :
    blocks * (depth*row) = (blocks*depth)*row := (Nat.mul_assoc ..).symm

theorem fewer (p k s : Nat) :
    sends p k s ≤ sends p k 1 := by
  unfold sends
  rw [Nat.div_one]
  exact Nat.mul_le_mul_left _ (Nat.add_le_add_right (Nat.div_le_self _ _) _)

theorem guests : sends 2 88 1 = 220 ∧ sends 2 88 8 = 66 ∧ bytes 2 88 528 = 104720 ∧
    updates 2 88 1 64 64 = 360448 ∧ updates 2 88 8 64 64 = 399872 := by decide
end Series32.Communication
