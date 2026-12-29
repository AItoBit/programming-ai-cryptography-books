import Std

/-! Exact arithmetic checks for the 32D laboratory. Rounding is modeled
on the two local binary32 grids. The trace is the published decimal
record, not an implementation of the floating-point solver. -/
namespace Series32.Budgets

-- Units of 2^(-50). The base entries 15/16 and -1/16 both have even
-- grid indices. Increasing the index moves the entry towards +infinity.
def offGap : Nat := 2^22
def diagGap : Nat := 2^26
def offset (p : Nat) : Nat := 2^50 / (16 * 2^p)

def nearestEven (gap n : Nat) : Nat :=
  let k := n / gap
  let twice := 2 * (n % gap)
  if twice < gap then k
  else if gap < twice then k + 1
  else k + k % 2

theorem even_endpoints :
    (2^46 : Nat) % (2 * offGap) = 0 ∧
    (15 * 2^46 : Nat) % (2 * diagGap) = 0 := by decide

theorem midpoint (gap n : Nat) (h : 2 * (n % gap) = gap) :
    nearestEven gap n = n / gap + (n / gap) % 2 := by
  simp [nearestEven, h]

theorem last_surviving_step :
    offset 24 = offGap ∧ nearestEven offGap (offset 24) = 1 ∧
    nearestEven diagGap (offset 24) = 0 := by decide

theorem lost_at_tie :
    2 * offset 25 = offGap ∧ nearestEven offGap (offset 25) = 0 ∧
    nearestEven diagGap (offset 25) = 0 := by decide

-- Base terms in each row cancel. Only the rounded offsets remain.
def rowTicks (p : Nat) : Nat :=
  15 * offGap * nearestEven offGap (offset p) +
  diagGap * nearestEven diagGap (offset p)

theorem stored_sums : rowTicks 24 = 15 * 2^22 ∧ rowTicks 25 = 0 ∧
    rowTicks 30 = 0 ∧ rowTicks 46 = 0 := by decide

-- Exact common denominator 10^32 for the audit_residual and forward_error
-- columns from 32D-mixed/results/trace.csv, p=22, method=mixed, steps 0..8.
def trace : List (Nat × Nat) :=
  [(15957968869458534000000000, 16162452656954670000000000000000),
   (1359722996175156500000000, 1385411559871022200000000000000),
   (120887211229337340000000, 118754804288944770000000000000),
   (11324623342178612000000, 10179318994268352000000000000),
   (934001948940108800000, 872465938747484500000000000),
   (88736017966115720000, 74809884375015800000000000),
   (5913215033382103000, 6411836565271998000000000),
   (598979955513995900, 616667001924833540000000),
   (62301653325338820, 23059327754208850000000)]

def residualPass (t : Nat × Nat) : Bool := t.1 ≤ 10^20
def bothPass (t : Nat × Nat) : Bool := residualPass t && t.2 ≤ 10^23

theorem first_pass : trace.length = 9 ∧ trace.findIdx residualPass = 5 ∧
    trace.findIdx bothPass = 8 := by decide

theorem step_five :
    748 * 10^23 < (trace[5]!).2 ∧ (trace[5]!).2 < 749 * 10^23 := by decide

/-- Conditional on an established forward-error bound for the system.
All three magnitudes use the same denominator. -/
theorem sufficient (q r err limit budget : Nat)
    (hbound : err ≤ q * r) (hr : r ≤ limit) (hsafe : q * limit ≤ budget) :
    err ≤ budget :=
  Nat.le_trans hbound (Nat.le_trans (Nat.mul_le_mul_left q hr) hsafe)

-- 2.38418e-16 is rounded down. Increasing the last digit by one would
-- invalidate the worst-case guarantee at this decimal precision.
def limit22 : Nat := 238418 * 10^11

theorem conservative_limit :
    2^22 * limit22 ≤ 10^23 ∧ 10^23 < 2^22 * (limit22 + 10^11) := by decide

theorem final_step : bothPass (trace[8]!) = true ∧ limit22 < (trace[8]!).1 ∧
    10^23 < 2^22 * (trace[8]!).1 := by decide

end Series32.Budgets
