import Std
namespace VerifiedPrograms

def specRev : List α → List α
  | [] => []
  | x :: xs => specRev xs ++ [x]

def reverseAux : List α → List α → List α
  | [], done => done
  | x :: xs, done => reverseAux xs (x :: done)

def reverse (xs : List α) : List α := reverseAux xs []

theorem accumulator_correct (xs done : List α) :
    reverseAux xs done = specRev xs ++ done := by
  induction xs generalizing done with
  | nil => rfl
  | cons x xs ih =>
    change reverseAux xs (x :: done) = (specRev xs ++ [x]) ++ done
    rw [ih]
    simp [List.append_assoc]

theorem spec_length (xs : List α) : (specRev xs).length = xs.length := by
  induction xs with
  | nil => rfl
  | cons x xs ih => simp [specRev, ih]

theorem spec_membership (v : α) (xs : List α) : v ∈ specRev xs ↔ v ∈ xs := by
  induction xs with
  | nil => rfl
  | cons x xs ih => simp [specRev, ih, or_comm]

theorem reverse_length (xs : List α) : (reverse xs).length = xs.length := by
  simp [reverse, accumulator_correct, spec_length]

theorem reverse_membership (v : α) (xs : List α) : v ∈ reverse xs ↔ v ∈ xs := by
  simpa [reverse, accumulator_correct] using spec_membership v xs

def insert (x : Nat) : List Nat → List Nat
  | [] => [x]
  | y :: ys => if x ≤ y then x :: y :: ys else y :: insert x ys

theorem insert_length (x : Nat) (xs : List Nat) :
    (insert x xs).length = xs.length + 1 := by
  induction xs with
  | nil => rfl
  | cons y ys ih =>
    by_cases h : x ≤ y <;> simp [insert, h, ih]

theorem insert_membership (a x : Nat) (xs : List Nat) :
    a ∈ insert x xs ↔ a = x ∨ a ∈ xs := by
  induction xs with
  | nil => simp [insert]
  | cons y ys ih =>
    by_cases h : x ≤ y <;> simp [insert, h, ih, or_comm, or_left_comm, or_assoc]

theorem insert_sorted (x : Nat) (xs : List Nat) (h : xs.Pairwise (· ≤ ·)) :
    (insert x xs).Pairwise (· ≤ ·) := by
  induction xs with
  | nil => simp [insert]
  | cons y ys ih =>
    have args := List.pairwise_cons.mp h
    by_cases le : x ≤ y
    · simp only [insert, if_pos le]
      apply List.pairwise_cons.mpr
      refine ⟨?_, h⟩
      intro z hz
      rcases List.mem_cons.mp hz with rfl | tail
      · exact le
      · exact Nat.le_trans le (args.1 z tail)
    · simp only [insert, if_neg le]
      apply List.pairwise_cons.mpr
      refine ⟨?_, ih args.2⟩
      intro z hz
      rcases (insert_membership z x ys).mp hz with rfl | tail
      · omega
      · exact args.1 z tail

def search (target : Nat) : List Nat → Bool
  | [] => false
  | x :: xs => if target = x then true else search target xs

theorem search_spec (target : Nat) (xs : List Nat) :
    search target xs = true ↔ target ∈ xs := by
  induction xs with
  | nil => simp [search]
  | cons x xs ih =>
    by_cases h : target = x <;> simp [search, h, ih]

theorem reverse_exercise : reverse [1,2,2,4] = ([4,2,2,1] : List Nat) := by decide
theorem insert_exercise : insert 2 [1,2,4] = [1,2,2,4] := by decide
theorem search_exercise :
    search 2 (insert 2 [1,4]) = true ∧ search 3 (reverse [1,4]) = false := by decide

#print axioms accumulator_correct
#print axioms spec_length
#print axioms spec_membership
#print axioms reverse_length
#print axioms reverse_membership
#print axioms insert_length
#print axioms insert_membership
#print axioms insert_sorted
#print axioms search_spec
#print axioms reverse_exercise
#print axioms insert_exercise
#print axioms search_exercise
end VerifiedPrograms
