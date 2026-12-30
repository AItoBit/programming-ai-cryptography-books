import Init

namespace Rank30

def clipped (lower upper value : Int) := min upper (max lower value)
def lowerOnly (lower value : Int) := max lower value
def upperOnly (upper value : Int) := min upper value

theorem clipped_within (lo hi x : Int) (h : lo ≤ hi) :
    lo ≤ clipped lo hi x ∧ clipped lo hi x ≤ hi := by
  unfold clipped
  constructor
  · exact Int.le_min.mpr ⟨h, Int.le_max_left ..⟩
  · exact Int.min_le_left ..

theorem lower_only_agrees (lo hi x : Int) (hlo : lo ≤ hi) (hx : x ≤ hi) :
    lowerOnly lo x = clipped lo hi x := by
  unfold lowerOnly clipped
  rw [Int.min_eq_right (Int.max_le.mpr ⟨hlo, hx⟩)]

theorem upper_witness (lo hi x : Int) (hlo : lo ≤ hi) (hx : hi < x) :
    lowerOnly lo x ≠ clipped lo hi x := by
  intro eq
  have a : x ≤ lowerOnly lo x := Int.le_max_right ..
  have b := (clipped_within lo hi x hlo).2
  omega

theorem exercise1_lower_case :
    lowerOnly (-4) (-6) = clipped (-4) 6 (-6) ∧
    clipped (-4) 6 8 = 6 ∧ lowerOnly (-4) 8 = 8 := by decide

def rankTwice (scores : List Nat) (score : Nat) : Nat :=
  2 * (scores.filter (· > score)).length + (scores.filter (· == score)).length + 1

def change (a b : Nat) : Int := (b : Int) - (a : Int)

theorem rank_swap (a b : Nat) : change b a = -change a b := by
  unfold change
  omega

theorem exercise2_ranks :
    rankTwice [12, 24, 17] 24 = 2 ∧
    rankTwice [12, 8, 24] 8 = 6 ∧
    rankTwice [12, 8, 24] 24 = 2 := by decide

theorem exercise3_negation :
    change (rankTwice [12, 24, 17] 24) (rankTwice [12, 8, 24] 8) = 4 := by decide

def firstAccepted (possible : List Bool) (cap : Nat) : Option Nat :=
  ((possible.take cap).zipIdx.find? fun a => a.1).map Prod.snd

theorem exercise4_cap :
    firstAccepted [false, true, true] 3 = some 1 ∧
    firstAccepted [false, true, true] 1 = none := by decide

theorem clipped_interior (lo hi x : Int) (left : lo ≤ x) (right : x ≤ hi) :
    clipped lo hi x = x := by
  unfold clipped
  rw [Int.max_eq_right left, Int.min_eq_right right]

theorem clipped_equal_bounds (b x : Int) : clipped b b x = b := by
  have h := clipped_within b b x (Int.le_refl b)
  exact Int.le_antisymm h.2 h.1

theorem exercise2_tie : rankTwice [5, 2, 2] 2 = 5 := by decide

end Rank30
