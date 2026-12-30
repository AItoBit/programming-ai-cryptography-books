import Init

namespace Inference29

def page (width position : Nat) := position / width
def offset (width position : Nat) := position % width

theorem reconstruct (w p : Nat) : w * page w p + offset w p = p := by
  simpa [page, offset, Nat.add_comm] using Nat.mod_add_div p w

theorem offset_lt (w p : Nat) (hw : 0 < w) : offset w p < w := Nat.mod_lt p hw

theorem distinct_cells (w p q : Nat)
    (hp : page w p = page w q) (ho : offset w p = offset w q) : p = q := by
  calc
    p = w * page w p + offset w p := (reconstruct w p).symm
    _ = w * page w q + offset w q := by rw [hp, ho]
    _ = q := reconstruct w q

/-- Translation through a physical-page table. No memory is read in this model. -/
def address (width pos : Nat) (table : List Nat) : Option Nat :=
  table[page width pos]?.map (fun slot => slot * width + offset width pos)

theorem address_exists (w pos : Nat) (table : List Nat) (h : page w pos < table.length) :
    address w pos table = some (table[page w pos] * w + offset w pos) := by
  simp [address, List.getElem?_eq_getElem h]

theorem exercise_page_crossing :
    [0, 1, 2].map (fun p => address 2 p [2, 0]) = [some 4, some 5, some 0] := by decide

def logicalCache (physical : List α) (table : List Nat) (width count : Nat) : List (Option α) :=
  (List.range count).map (fun p => (address width p table).bind fun a => physical[a]?)

theorem lookup_preserves_order (physical : List α) (table : List Nat)
    (w count : Nat) (reference : Nat → Option α)
    (h : ∀ p, p < count → (address w p table).bind (fun a => physical[a]?) = reference p) :
    logicalCache physical table w count = (List.range count).map reference := by
  apply List.map_congr_left
  intro p hp
  exact h p (List.mem_range.mp hp)

theorem exercise_cache_value :
    logicalCache [30, 0, 0, 0, 10, 20] [2, 0] 2 3 = [some 10, some 20, some 30] := by decide

def remaining (steps : List Nat) : Nat := steps.foldr (· + ·) 0

def tick (active : List Nat) : List Nat := active.map (· - 1)

theorem progress (active : List Nat) (h : ∀ n ∈ active, 0 < n) :
    remaining (tick active) + active.length = remaining active := by
  induction active with
  | nil => rfl
  | cons x xs ih =>
    have head : 0 < x := h x (by simp)
    have tail : ∀ n ∈ xs, 0 < n := by intro n hn; exact h n (by simp [hn])
    have rest := ih tail
    simp [remaining, tick] at rest ⊢
    omega

def survivors (active : List Nat) : List Nat := (tick active).filter (· > 0)

theorem survivors_fit (active : List Nat) : (survivors active).length ≤ active.length := by
  simpa [survivors, tick] using List.length_filter_le (p := fun x => decide (x > 0)) (tick active)

theorem exercise_refill : survivors [3, 1] = [2] ∧ ([2] ++ [2]).length = 2 := by decide

theorem exercise_one_token : survivors [1] = [] ∧ remaining (tick [1]) = 0 := by decide

def maxIndex (xs : List Int) : Nat :=
  ((xs.zipIdx).foldl (fun best cand =>
    if best.1 < cand.1 then cand else best) (xs.headD 0, 0)).2

theorem exercise_first_tie : maxIndex [-1, 5, 5, 0] = 1 := by decide

end Inference29
