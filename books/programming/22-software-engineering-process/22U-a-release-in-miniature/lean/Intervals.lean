import Std
namespace Rangeunit
def clamp (lo hi x : Int) : Int := if x < lo then lo else if hi < x then hi else x
theorem clamp_in (lo hi x : Int) (ordered : lo ≤ hi) : lo ≤ clamp lo hi x ∧ clamp lo hi x ≤ hi := by
  unfold clamp
  split
  · omega
  · split <;> omega
theorem in_place (lo hi x : Int) (lower : lo ≤ x) (upper : x ≤ hi) : clamp lo hi x = x := by
  unfold clamp
  split
  · omega
  · split <;> omega
def overlap (a b c d : Int) : Option (Int × Int) :=
  let l := max a c
  let h := min b d
  if l ≤ h then some (l,h) else none
theorem membership (a b c d x : Int) :
    (max a c ≤ x ∧ x ≤ min b d) ↔ (a ≤ x ∧ x ≤ b ∧ c ≤ x ∧ x ≤ d) := by
  constructor
  · intro h
    have al := Int.le_trans (Int.le_max_left a c) h.1
    have cl := Int.le_trans (Int.le_max_right a c) h.1
    have bu := Int.le_trans h.2 (Int.min_le_left b d)
    have du := Int.le_trans h.2 (Int.min_le_right b d)
    exact ⟨al, bu, cl, du⟩
  · intro h
    exact ⟨Int.max_le.mpr ⟨h.1,h.2.2.1⟩, Int.le_min.mpr ⟨h.2.1,h.2.2.2⟩⟩
theorem touching : overlap (-2) 3 3 9 = some (3,3) := by decide
theorem disjoint : overlap (-2) 2 3 9 = none := by decide
theorem clamp_example : clamp (-2) 3 (-4) = -2 := by decide
#print axioms clamp_in
#print axioms in_place
#print axioms membership
#print axioms touching
#print axioms disjoint
#print axioms clamp_example
end Rangeunit
