import Std
namespace Roofline

def bytes (cells : Nat) := 8 * cells
def flops (cells rounds : Nat) := 2 * cells * rounds

def bound (peak bandwidth intensity : Nat) :=
  min peak (bandwidth * intensity)

theorem compute_ceiling (p b i : Nat) : bound p b i ≤ p := Nat.min_le_left p (b*i) 
theorem memory_ceiling (p b i : Nat) : bound p b i ≤ b*i := Nat.min_le_right p (b*i)

theorem memory_phase (p b i : Nat) (h : b*i ≤ p) :
    bound p b i = b*i := by simp [bound, Nat.min_eq_right h]

theorem compute_phase (p b i : Nat) (h : p ≤ b*i) :
    bound p b i = p := by simp [bound, Nat.min_eq_left h]

theorem intensity_exact (cells rounds : Nat) :
    4 * flops cells rounds = bytes cells * rounds := by
  calc
    4 * flops cells rounds = (4 * 2) * cells * rounds := by
      simp only [flops, Nat.mul_assoc]
    _ = bytes cells * rounds := rfl

theorem zero_work (p b : Nat) : bound p b 0 = 0 := by simp [bound]

theorem case_at_knee : bound 40 20 2 = 40 := rfl
theorem case_bandwidth_limited : bound 40 20 1 = 20 := rfl
theorem case_compute_limited : bound 40 20 12 = 40 := rfl
theorem edge_example : bytes 4097 = 32776 ∧ flops 4097 3 = 24582 := ⟨rfl, rfl⟩

#print axioms compute_ceiling
#print axioms memory_ceiling
#print axioms memory_phase
#print axioms compute_phase
#print axioms intensity_exact
#print axioms zero_work
#print axioms case_at_knee
#print axioms case_bandwidth_limited
#print axioms case_compute_limited
#print axioms edge_example
end Roofline
