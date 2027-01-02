import Std
namespace Ragged
def slots (rows width : Nat) := rows * width
def waste (rows width block : Nat) := slots rows block - slots rows width
def segmented (widths : List Nat) : Nat := widths.sum
theorem covers (rows width block : Nat) (fit : width ≤ block) :
    slots rows width + waste rows width block = slots rows block := by
  have h : rows * width ≤ rows * block := Nat.mul_le_mul_left rows fit
  unfold waste slots
  omega
theorem split_count (rows width : Nat) (pieces : List Nat)
    (complete : segmented pieces = width) :
    slots rows (segmented pieces) = slots rows width := by rw [complete]
theorem part (a b : List Int) : (a ++ b).sum = a.sum + b.sum := by
  induction a with
  | nil => simp
  | cons x xs ih => simp [ih, Int.add_assoc]
theorem zero_tail (values : List Int) (extra : Nat) :
    (values ++ List.replicate extra 0).sum = values.sum := by
  rw [part]
  have h : (List.replicate extra (0 : Int)).sum = 0 := by
    induction extra with
    | zero => rfl
    | succ n ih => simp [List.replicate_succ, ih]
  simp [h]
theorem dyadic_case : segmented [64,1] = 65 ∧ waste 9 65 128 = 567 :=
  ⟨rfl,rfl⟩
theorem two_piece_case : segmented [128,2] = 130 ∧ waste 15 130 256 = 1890 :=
  ⟨rfl,rfl⟩
theorem boundary : waste 3 32 32 = 0 := rfl
theorem nonzero_padding_changes : ([4,3,1] : List Int).sum ≠ [4,3].sum := by decide
#print axioms covers
#print axioms split_count
#print axioms part
#print axioms zero_tail
#print axioms dyadic_case
#print axioms two_piece_case
#print axioms boundary
#print axioms nonzero_padding_changes
end Ragged
