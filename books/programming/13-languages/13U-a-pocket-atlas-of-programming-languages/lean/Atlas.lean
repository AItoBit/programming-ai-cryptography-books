namespace Atlas

def countBy (p : Char → Bool) (xs : List Char) : Nat := (xs.filter p).length
def digits (xs : List Char) : Nat := countBy (fun c => decide ('0' ≤ c ∧ c ≤ '9')) xs
def breaks (xs : List Char) : Nat := countBy (· == '\n') xs
def bytes (s : String) : Nat := s.utf8ByteSize
def points (s : String) : Nat := s.toList.length
def present (xs : List Char) : Nat := if xs.isEmpty then 1 else 0

theorem count_append (p : Char → Bool) (xs ys : List Char) :
    countBy p (xs ++ ys) = countBy p xs + countBy p ys := by
  simp [countBy]

theorem utf8_and_points_differ : bytes "é" = 2 ∧ points "é" = 1 := by decide
theorem separated_marks : bytes "é" = 3 ∧ points "é" = 2 := by decide
theorem no_final_break : breaks ['α', '\n', 'β'] = 1 := by decide
theorem ascii_only : digits ['٣', '7', '９'] = 1 := by decide

theorem presence_is_empty (xs : List Char) : present xs = 1 ↔ xs = [] := by
  cases xs <;> simp [present]

#print axioms count_append
#print axioms utf8_and_points_differ
#print axioms separated_marks
#print axioms no_final_break
#print axioms ascii_only
#print axioms presence_is_empty

end Atlas
