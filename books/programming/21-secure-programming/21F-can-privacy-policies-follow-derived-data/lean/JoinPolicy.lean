import Std
namespace Derived
structure Row where
  id : Nat
  pub : Nat
  priv : Nat
def publicKey (r : Row) : Nat × Nat := (r.id,r.pub)
def privateKey (r : Row) : Nat × Nat := (r.id,r.priv)
def pairs : List (Nat × Nat) → List (Nat × Nat) → List (Nat × Nat)
  | [], _ => []
  | l :: rest, right =>
    (right.filterMap fun r => if l.2 = r.2 then some (l.1,r.1) else none) ++ pairs rest right
theorem pairs_empty (left : List (Nat × Nat)) : pairs left [] = [] := by
  induction left with
  | nil => rfl
  | cons row rows ih => simp [pairs, ih]
inductive Key where
  | publicField | privateField
def join (key : Key) (left right : List Row) : List (Nat × Nat) :=
  let projection := match key with | .publicField => publicKey | .privateField => privateKey
  pairs (left.map projection) (right.map projection)
def release (key : Key) (left right : List Row) : Option (List (Nat × Nat)) :=
  match key with
  | .publicField => some (join key left right)
  | .privateField => none
theorem allowed_join_equal (l l' r r' : List Row)
    (sameL : l.map publicKey = l'.map publicKey) (sameR : r.map publicKey = r'.map publicKey) :
    join .publicField l r = join .publicField l' r' := by simp [join,sameL,sameR]
theorem release_equal (key : Key) (l l' r r' : List Row)
    (sameL : l.map publicKey = l'.map publicKey) (sameR : r.map publicKey = r'.map publicKey) :
    release key l r = release key l' r' := by
  cases key with
  | publicField => simpa [release] using allowed_join_equal l l' r r' sameL sameR
  | privateField => rfl
theorem equality_leaks :
    join .privateField [⟨1,2,7⟩] [⟨2,2,7⟩] ≠
    join .privateField [⟨1,2,7⟩] [⟨2,2,9⟩] := by decide
theorem stable_block :
    join .privateField [⟨1,5,7⟩] [⟨2,6,7⟩] =
    join .privateField [⟨1,5,9⟩] [⟨2,6,9⟩] ∧
    release .privateField [⟨1,5,7⟩] [⟨2,6,7⟩] = none := ⟨rfl,rfl⟩
theorem empty_side (key : Key) (left : List Row) : join key left [] = [] := by
  cases key <;> exact pairs_empty _
#print axioms allowed_join_equal
#print axioms release_equal
#print axioms equality_leaks
#print axioms stable_block
#print axioms empty_side
end Derived
