import Std
namespace Series32.Mixed

/- In orthogonal coordinates (e,v) of equal length, multiply both sides
by q = 2^p. The common squared length cancels in every relative norm. -/
def mul (q : Int) (x : Int × Int) := (x.1,q*x.2)
def diff (x y : Int × Int) := (x.1-y.1,x.2-y.2)
def sq (x : Int × Int) := x.1*x.1 + x.2*x.2
def target : Int × Int := (1,1)
def probe : Int × Int := (0,1)

theorem exact_error (q : Int) :
    sq (diff target probe) = 1 ∧ sq target = 2 ∧
    sq (diff (mul q target) (mul q probe)) = 1 ∧ sq (mul q target) = 1+q*q := by
  simp [sq, diff, target, probe, mul]

theorem hidden (q budgetInv : Nat) (h : budgetInv ≤ q) :
    1 * (budgetInv*budgetInv) < 1+q*q := by
  have := Nat.mul_le_mul h h
  omega

theorem p46 : (50000000000000 : Nat)^2 < 1 + (2^46)^2 ∧
    (1000000000 : Nat)^2 > 2 := by decide

theorem correct_exactly (x : Int × Int) :
    let d := diff target x
    (x.1+d.1,x.2+d.2) = target := by
  simp [diff, target] <;> omega
end Series32.Mixed

