import Std

namespace NestedPipeline

abbrev Groups := List (List Int)

def frame (rows : Groups) : Nat × Groups := (rows.length, rows)
def unframe (packet : Nat × Groups) : Option Groups :=
  if packet.1 = packet.2.length then some packet.2 else none

theorem round_trip (rows : Groups) : unframe (frame rows) = some rows := by
  simp [unframe, frame]

theorem count_mismatch (n : Nat) (rows : Groups) (bad : n ≠ rows.length) :
    unframe (n, rows) = none := by simp [unframe, bad]

def dropEmpty : Groups → Groups
  | [] => []
  | [] :: rest => dropEmpty rest
  | (x :: xs) :: rest => (x :: xs) :: dropEmpty rest

theorem no_failure_without_empty (rows : Groups) (h : [] ∉ rows) :
    dropEmpty rows = rows := by
  induction rows with
  | nil => rfl
  | cons row rest ih =>
    have hr : [] ∉ rest := by
      intro hm
      apply h
      simp [hm]
    cases row with
    | nil => simp at h
    | cons x xs => simp [dropEmpty, ih hr]

def acceptsInt32 (x : Int) : Bool := decide (-2147483648 ≤ x ∧ x ≤ 2147483647)

theorem empty_shapes : frame ([] : Groups) ≠ frame [[]] := by decide

theorem signed_edges : acceptsInt32 (-2147483648) = true ∧
    acceptsInt32 2147483647 = true ∧ acceptsInt32 2147483648 = false := by decide

theorem smallest_failure : dropEmpty ([[]] : Groups) ≠ [[]] ∧
    dropEmpty ([] : Groups) = [] := by decide

theorem preserves_middle : unframe (frame ([[], [0]] : Groups)) = some [[], [0]] :=
    round_trip _

#print axioms round_trip
#print axioms count_mismatch
#print axioms no_failure_without_empty
#print axioms empty_shapes
#print axioms signed_edges
#print axioms smallest_failure
#print axioms preserves_middle

end NestedPipeline
