import Series32.Halos
import Series32.Evidence

/-! Numerical Solvers Across Many Cores, exercises 1–5.
The data checks use rounded measurements. The stencil arguments use exact integers. -/

namespace Series32.HeatExercises
open Halos

/-- Exercise 1. Numerator for r = p/q, after clearing the denominator q. -/
def weighted (p q c n s w e : Int) := (q-4*p)*c + p*(n+s+w+e)

theorem lower_bound (p q a c n s w e : Int) (hp : 0 ≤ p) (h : 4*p ≤ q)
    (hc : a ≤ c) (hn : a ≤ n) (hs : a ≤ s) (hw : a ≤ w) (he : a ≤ e) :
    q*a ≤ weighted p q c n s w e := by
  have h₁ := Int.mul_le_mul_of_nonneg_left hc (show 0 ≤ q-4*p by omega)
  have h₂ := Int.mul_le_mul_of_nonneg_left (show a+a+a+a ≤ n+s+w+e by omega) hp
  rw [Int.sub_mul, Int.mul_assoc] at h₁
  simp only [Int.mul_add] at h₂
  unfold weighted
  simp only [Int.mul_add]
  omega

theorem threshold (p q : Int) (hp : 0 ≤ p) (_hq : 0 < q) :
    (∀ a b c n s w e : Int, (a ≤ c ∧ c ≤ b) → (a ≤ n ∧ n ≤ b) →
      (a ≤ s ∧ s ≤ b) → (a ≤ w ∧ w ≤ b) → (a ≤ e ∧ e ≤ b) →
      q*a ≤ weighted p q c n s w e ∧ weighted p q c n s w e ≤ q*b) ↔ 4*p ≤ q := by
  constructor
  · intro h
    have hz := (h 0 1 1 0 0 0 0 (by decide) (by decide) (by decide)
      (by decide) (by decide)).1
    simp [weighted] at hz
    omega
  · intro h a b c n s w e hc hn hs hw he
    refine ⟨lower_bound p q a c n s w e hp h hc.1 hn.1 hs.1 hw.1 he.1, ?_⟩
    have hu := lower_bound p q (-b) (-c) (-n) (-s) (-w) (-e) hp h
      (by omega) (by omega) (by omega) (by omega) (by omega)
    simp only [weighted, Int.mul_add, Int.mul_neg] at hu ⊢
    omega

/-- Exercise 2. Published maxima in units of 10^-13. Each successive
error ratio lies strictly between 4 and 4.01 on the reported grids. -/
def nearFour (x y : Nat) : Prop := 4*y < x ∧ 100*x < 401*y

theorem refinement :
    nearFour 531129400 132721400 ∧ nearFour 132721400 33176550 ∧
    nearFour 33176550 8293901 := by
  unfold nearFour
  decide

/-- Exercise 3. Total rows assigned before rank k. -/
def cut (q r k : Nat) := k*q + min k r

theorem rank_length (q r k : Nat) :
    cut q r (k+1) = cut q r k + (if k < r then q+1 else q) := by
  unfold cut
  rw [Nat.succ_mul]
  split <;> omega

theorem all_rows (rows ranks : Nat) (hp : 0 < ranks) :
    cut (rows/ranks) (rows%ranks) ranks = rows := by
  unfold cut
  rw [Nat.min_eq_right (Nat.le_of_lt (Nat.mod_lt rows hp)), Nat.div_add_mod]

theorem four_ranks : [0,1,2,3,4].map (cut 31 3) = [0,32,64,96,127] := by decide

/-- Exercise 4. Compare a unit impulse with the all-zero field.
At time two the output has denominator 64, so the value one means 1/64. -/
def impulse : Field Int := fun i j => if i = 31 ∧ j = 64 then 1 else 0
def plate : Field Bool := fun i j => decide (0 < i ∧ i < 128 ∧ 0 < j ∧ j < 128)

theorem one_row_fails :
    (∀ i, Band 33 64 1 0 i → ∀ j, impulse i j = 0) ∧
    run (heat plate) impulse 2 33 64 = 1 ∧
    run (heat plate) (fun _ _ => 0) 2 33 64 = 0 := by
  refine ⟨?_, by decide, by decide⟩
  intro i h j
  unfold Band at h
  unfold impulse
  rw [if_neg (by omega)]

/-- Exercise 5. Longest rank times in trial order, rounded to 100 ns. -/
def totals : List Nat := [287793,113167,102028,536171,139669,122244,487532,354615,291278]

theorem timing :
    let ordered := totals.foldr Evidence.ins []
    ordered[2]? = some 122244 ∧ ordered[4]? = totals[0]? ∧
    ordered[4]? = some (236608+51185) ∧ ordered[6]? = some 354615 ∧
    236608+238122 > 287793 := by decide

end Series32.HeatExercises

