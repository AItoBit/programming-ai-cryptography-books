import Std

namespace FairShare

def bucket (total seats rank : Nat) : Nat :=
  total / seats + if rank < total % seats then 1 else 0

def assign (total seats offset index : Nat) : Nat :=
  bucket total seats ((index + seats - offset % seats) % seats)

theorem split_total (total seats : Nat) :
    total / seats * seats + total % seats = total := by
  rw [Nat.mul_comm, Nat.add_comm]
  exact Nat.mod_add_div total seats

theorem bucket_bounds (total seats rank : Nat) :
    total / seats ≤ bucket total seats rank ∧ bucket total seats rank ≤ total / seats + 1 := by
  unfold bucket
  split <;> omega

theorem spread (total seats left right : Nat) :
    bucket total seats left ≤ bucket total seats right + 1 := by
  have a := bucket_bounds total seats left
  have b := bucket_bounds total seats right
  omega

theorem periodic (total seats offset index : Nat) :
    assign total seats (offset + seats) index = assign total seats offset index := by
  unfold assign
  rw [Nat.add_mod_right]

def distribution (total seats offset : Nat) : List Nat :=
  (List.range seats).map (assign total seats offset)

theorem length_ok (total seats offset : Nat) :
    (distribution total seats offset).length = seats := by
  simp [distribution]

theorem initial_example : distribution 11 4 0 = [3,3,3,2] := by decide
theorem rotated_example : distribution 11 4 3 = [3,3,2,3] := by decide
theorem sparse_example : distribution 2 4 0 = [1,1,0,0] := by decide
theorem empty_work_example : distribution 0 3 0 = [0,0,0] := by decide

#print axioms split_total
#print axioms bucket_bounds
#print axioms spread
#print axioms periodic
#print axioms length_ok
#print axioms initial_example
#print axioms rotated_example
#print axioms sparse_example
#print axioms empty_work_example

end FairShare
