import Series32.Reduction
import Series32.Communication

/-! Worked exercises in the 32P and 32F companion books. Costs use
integer ticks, an interior rank, equal bandwidth and no overlap. -/
namespace Series32.Tradeoffs
open Reduction Communication

def pulse (i j r c : Nat) : Int := if r = i ∧ c = j then 8 else 0

theorem corner :
    let f := stencil8 (pulse 0 2) 2 3
    [f 0 0,f 0 1,f 0 2,f 1 0,f 1 1,f 1 2] = [0,8,32,0,0,8] ∧
    total f 2 3 = 8*6 ∧ total (stencil8 (pulse 1 1) 3 3) 3 3 = 8*8 := by decide

theorem tail :
    513*517 = 1036*256+5 ∧ (513*517)%256 = 5 ∧ (1037+255)/256 = 5 := by decide

theorem two_tests :
    (16384-12288:Nat) ≤ 5000 ∧ (16384-12288:Nat) > 16384/100 ∧
    (16384:Nat)/100 = 163 := by decide

theorem ledger : 2*(4-1)*(88/8) = 66 ∧ sends 4 88 8 = 3*66 := by decide

/-- Over a block of s steps compare one start plus redundant work to
s starts. Cancel the identical bandwidth and mandatory stencil costs.
Each additional row costs W * gamma. -/
def extended (a w g s : Nat) := a + (s-1)*(s*(w*g))
theorem break_even (a w g s : Nat) (hs : 1 < s) :
    extended a w g s < s*a ↔ s*(w*g) < a := by
  have he : s*a = a + (s-1)*a := by
    conv => lhs; lhs; rw [show s = (s-1)+1 by omega]
    rw [Nat.succ_mul,Nat.add_comm]
  unfold extended
  rw [he,Nat.add_lt_add_iff_left]
  exact ⟨Nat.lt_of_mul_lt_mul_left, fun h => Nat.mul_lt_mul_of_pos_left h (by omega)⟩

/-- 5000 ns per start, 1 ns per cell, width 256. All depths divide 5000. -/
def extra (s : Nat) := 5000/s + (s-1)*256
theorem optimum :
    extra 4 = 2018 ∧ extra 4 < extra 1 ∧ extra 4 < extra 2 ∧ extra 4 < extra 8 := by decide

def comparable (p k q l : Nat) := (p == q && k == l && k%p == 0)
theorem confounding :
    comparable 1 81 8 88 = false ∧ comparable 8 88 8 88 = true := by decide
end Series32.Tradeoffs
