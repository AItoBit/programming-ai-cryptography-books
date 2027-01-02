import Std
namespace StallAlignment
theorem shifted_bounds (lo hi anchor offset : Nat) (a : lo ≤ anchor) (b : anchor ≤ hi) :
    lo + offset ≤ anchor + offset ∧ anchor + offset ≤ hi + offset := by omega
theorem equal_width (lo hi offset : Nat) :
    hi + offset - (lo + offset) = hi - lo := by omega
theorem gap_adds (finish start later : Nat) (a : finish ≤ start) (b : start ≤ later) :
    later - finish = (start - finish) + (later - start) := by omega
theorem example_window (anchor : Nat) (a : 100 ≤ anchor) (b : anchor ≤ 108) :
    131 ≤ anchor + 31 ∧ anchor + 31 ≤ 139 := by omega
theorem fixture_reduction :
    (55-31 : Nat) - (36-31 : Nat) = 19 ∧ (52-40 : Nat) - (45-40 : Nat) = 7 := by decide
theorem reversed_rejection : ¬ (56 : Nat) ≤ 55 := by decide
#print axioms shifted_bounds
#print axioms equal_width
#print axioms gap_adds
#print axioms example_window
#print axioms fixture_reduction
#print axioms reversed_rejection
end StallAlignment
