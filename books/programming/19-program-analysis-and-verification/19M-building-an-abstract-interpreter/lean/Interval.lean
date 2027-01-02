import Std.Tactic

namespace AbstractInterpreter

structure Bounds where
  lo : Int
  hi : Int

def Contains (bounds : Bounds) (value : Int) : Prop :=
  bounds.lo ≤ value ∧ value ≤ bounds.hi

def advance (bounds : Bounds) (left right : Int) : Bounds :=
  ⟨bounds.lo + left, bounds.hi + right⟩

def analyze (left right seed : Int) : Nat → Bounds
  | 0 => ⟨seed, seed⟩
  | n + 1 => advance (analyze left right seed n) left right

inductive Reach (left right : Int) : Nat → Int → Int → Prop
  | start (seed) : Reach left right 0 seed seed
  | leftStep {n seed value} :
      Reach left right n seed value → Reach left right (n + 1) seed (value + left)
  | rightStep {n seed value} :
      Reach left right n seed value → Reach left right (n + 1) seed (value + right)

theorem step_sound {bounds : Bounds} {left right value delta : Int}
    (inside : Contains bounds value) (lower : left ≤ delta) (upper : delta ≤ right) :
    Contains (advance bounds left right) (value + delta) := by
  change bounds.lo ≤ value ∧ value ≤ bounds.hi at inside
  obtain ⟨lo, hi⟩ := inside
  change bounds.lo + left ≤ value + delta ∧ value + delta ≤ bounds.hi + right
  omega

theorem sound {left right : Int} (ordered : left ≤ right) {n seed value}
    (reached : Reach left right n seed value) :
    Contains (analyze left right seed n) value := by
  induction reached with
  | start seed =>
      exact ⟨Int.le_refl seed, Int.le_refl seed⟩
  | leftStep _ ih =>
      exact step_sound ih (Int.le_refl left) ordered
  | rightStep _ ih =>
      exact step_sound ih ordered (Int.le_refl right)

theorem lower_attainable (left right seed : Int) (n : Nat) :
    Reach left right n seed (analyze left right seed n).lo := by
  induction n with
  | zero => exact Reach.start seed
  | succ n ih => exact Reach.leftStep ih

theorem upper_attainable (left right seed : Int) (n : Nat) :
    Reach left right n seed (analyze left right seed n).hi := by
  induction n with
  | zero => exact Reach.start seed
  | succ n ih => exact Reach.rightStep ih

theorem safe_outside {left right : Int} (ordered : left ≤ right) {n seed target}
    (outside : target < (analyze left right seed n).lo ∨
      (analyze left right seed n).hi < target) :
    ¬ Reach left right n seed target := by
  intro reached
  have inside := sound ordered reached
  change (analyze left right seed n).lo ≤ target ∧
    target ≤ (analyze left right seed n).hi at inside
  omega

theorem parity_sound {left right : Int}
    (left_even : left % 2 = 0) (right_even : right % 2 = 0) {n seed value}
    (reached : Reach left right n seed value) : value % 2 = seed % 2 := by
  induction reached with
  | start _ => rfl
  | leftStep _ ih => omega
  | rightStep _ ih => omega

theorem safe_parity {left right : Int}
    (left_even : left % 2 = 0) (right_even : right % 2 = 0) {n seed target}
    (mismatch : target % 2 ≠ seed % 2) :
    ¬ Reach left right n seed target := by
  intro reached
  exact mismatch (parity_sound left_even right_even reached)

theorem zero_only {left right seed value : Int}
    (reached : Reach left right 0 seed value) :
    value = seed := by
  cases reached
  rfl

theorem even_hole :
    Contains (analyze 0 2 0 3) 3 ∧ ¬ Reach 0 2 3 0 3 := by
  constructor
  · change (0 : Int) ≤ 3 ∧ 3 ≤ 6
    decide
  · exact safe_parity (by decide) (by decide) (by decide)

theorem even_violation : Reach 0 2 3 0 4 :=
  Reach.leftStep (Reach.rightStep (Reach.rightStep (Reach.start 0)))

theorem negative_and_positive :
    (analyze (-3) 2 1 3).lo = -8 ∧ (analyze (-3) 2 1 3).hi = 7 :=
  ⟨rfl, rfl⟩

theorem signed_parity : ¬ Reach (-4) 2 2 (-3) (-2) := by
  exact safe_parity (by decide) (by decide) (by decide)

theorem zero_target_five : Reach (-2) 7 0 5 5 :=
  Reach.start 5

theorem zero_target_four : ¬ Reach (-2) 7 0 5 4 := by
  intro reached
  have equal := zero_only reached
  omega

theorem negative_states {value : Int} (reached : Reach (-3) 2 3 1 value) :
    value = -8 ∨ value = -3 ∨ value = 2 ∨ value = 7 := by
  cases reached <;> rename_i two
  all_goals cases two <;> rename_i one
  all_goals cases one <;> rename_i zero
  all_goals cases zero <;> decide

theorem negative_hole : ¬ Reach (-3) 2 3 1 (-4) := by
  intro reached
  rcases negative_states reached with h | h | h | h <;> omega

theorem positive_odd : Reach (-4) 2 2 (-3) 1 :=
  Reach.rightStep (Reach.rightStep (Reach.start (-3)))

#print axioms zero_target_five
#print axioms zero_target_four
#print axioms negative_states
#print axioms negative_hole
#print axioms positive_odd
#print axioms step_sound
#print axioms sound
#print axioms lower_attainable
#print axioms upper_attainable
#print axioms safe_outside
#print axioms parity_sound
#print axioms safe_parity
#print axioms zero_only
#print axioms even_hole
#print axioms even_violation
#print axioms negative_and_positive
#print axioms signed_parity

end AbstractInterpreter
