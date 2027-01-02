import Std
namespace Traversal

def total : List Nat → Nat
  | [] => 0
  | x :: xs => x + total xs

theorem total_append (xs ys : List Nat) :
    total (xs ++ ys) = total xs + total ys := by
  induction xs with
  | nil => simp [total]
  | cons x xs ih => simp [total, ih, Nat.add_assoc]

def rowsSum : List (List Nat) → Nat
  | [] => 0
  | r :: rs => total r + rowsSum rs

def heads : List (List Nat) → List Nat
  | [] => []
  | [] :: rs => heads rs
  | (x :: _) :: rs => x :: heads rs

def tails : List (List Nat) → List (List Nat) :=
  List.map List.tail

theorem column_split (rs : List (List Nat)) :
    rowsSum rs = total (heads rs) + rowsSum (tails rs) := by
  induction rs with
  | nil => rfl
  | cons r rs ih =>
    cases r <;> simp [rowsSum, tails, heads, total, ih, Nat.add_assoc,
      Nat.add_comm, Nat.add_left_comm]

def columns : Nat → List (List Nat) → Nat
  | 0, _ => 0
  | n + 1, rs => total (heads rs) + columns n (tails rs)

def bounded (n : Nat) (rs : List (List Nat)) : Prop :=
  ∀ r, r ∈ rs → r.length ≤ n

theorem empty_columns (rs : List (List Nat)) (b : bounded 0 rs) : rowsSum rs = 0 := by
  induction rs with
  | nil => rfl
  | cons r rs ih =>
    have remaining : bounded 0 rs := fun row hr => b row (by simp [hr])
    have h : r.length ≤ 0 := b r (by simp)
    cases r with
    | nil => simpa [rowsSum, total] using ih remaining
    | cons x xs => simp at h

theorem tails_bounded (n : Nat) (rs : List (List Nat)) (h : bounded (n+1) rs) :
    bounded n (tails rs) := by
  intro r hr
  change r ∈ rs.map List.tail at hr
  obtain ⟨original, hin, heq⟩ := List.mem_map.mp hr
  subst r
  have bound := h original hin
  cases original with
  | nil => simp
  | cons x xs => simpa using bound

theorem column_order (n : Nat) (rs : List (List Nat)) (b : bounded n rs) :
    columns n rs = rowsSum rs := by
  induction n generalizing rs with
  | zero => exact (empty_columns rs b).symm
  | succ n ih =>
    rw [columns, ih (tails rs) (tails_bounded n rs b)]
    exact (column_split rs).symm

theorem row_segment (w : Nat) (xs : List Nat) :
    total (xs.take w) + total (xs.drop w) = total xs := by
  rw [← total_append, List.take_append_drop]

theorem column_segment (w : Nat) (rs : List (List Nat)) :
    rowsSum (rs.map (List.take w)) + rowsSum (rs.map (List.drop w)) = rowsSum rs := by
  induction rs with
  | nil => rfl
  | cons r rs ih =>
    simp only [List.map_cons, rowsSum]
    rw [show total (List.take w r) + rowsSum (List.map (List.take w) rs) +
          (total (List.drop w r) + rowsSum (List.map (List.drop w) rs)) =
          (total (List.take w r) + total (List.drop w r)) +
          (rowsSum (List.map (List.take w) rs) + rowsSum (List.map (List.drop w) rs)) by
        simp [Nat.add_assoc, Nat.add_comm, Nat.add_left_comm]]
    rw [row_segment, ih]

theorem row_group (w : Nat) (rs : List (List Nat)) :
    rowsSum (rs.take w) + rowsSum (rs.drop w) = rowsSum rs := by
  induction w generalizing rs with
  | zero => simp [rowsSum]
  | succ n ih =>
    cases rs with
    | nil => rfl
    | cons r rs => simpa [rowsSum, Nat.add_assoc] using congrArg (total r + ·) (ih rs)

theorem rectangular_example :
    columns 3 [[0, 1, 2], [3, 4, 5]] = 15 ∧
      rowsSum [[0, 1, 2], [3, 4, 5]] = 15 := ⟨rfl, rfl⟩

theorem partial_tile_example :
    rowsSum ([[0, 1, 2], [3, 4, 5]].map (List.take 2)) = 8 ∧
    rowsSum ([[0, 1, 2], [3, 4, 5]].map (List.drop 2)) = 7 := ⟨rfl, rfl⟩

theorem truncated_example :
    columns 2 [[0, 1, 2], [3, 4, 5]] ≠ rowsSum [[0, 1, 2], [3, 4, 5]] := by
  decide

#print axioms total_append
#print axioms column_split
#print axioms column_order
#print axioms row_segment
#print axioms column_segment
#print axioms row_group
#print axioms rectangular_example
#print axioms partial_tile_example
#print axioms truncated_example

end Traversal
