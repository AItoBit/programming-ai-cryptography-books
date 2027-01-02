namespace Placement

def choose (cost : Nat → Nat) (best : Nat) : List Nat → Nat
  | [] => best
  | x :: tail => choose cost (if cost x < cost best then x else best) tail

theorem no_worse_than_first (cost : Nat → Nat) (best : Nat) (xs : List Nat) :
    cost (choose cost best xs) ≤ cost best := by
  induction xs generalizing best with
  | nil => exact Nat.le_refl _
  | cons x tail ih =>
    by_cases h : cost x < cost best
    · rw [choose, if_pos h]
      exact Nat.le_trans (ih x) (Nat.le_of_lt h)
    · rw [choose, if_neg h]
      exact ih best

def static (i : Nat) : Bool := i >= 2
def adaptive (i : Nat) : Bool := i == 1 || i == 3

def cross (p : Nat → Bool) (trace : List (Nat × Nat × Nat)) : Nat :=
  ((trace.filter fun (a,b,_) => p a != p b).map fun (_,_,n) => n).sum

def moves (p old : Nat → Bool) : Nat :=
  ([0,1,2,3].filter fun i => p i != old i).length

def score (p old : Nat → Bool) (trace : List (Nat × Nat × Nat)) : Nat :=
  (trace.map fun (_,_,n) => n).sum + 8 * cross p trace + 300 * moves p old

def burst : List (Nat × Nat × Nat) := [(0,1,6),(2,3,6),(0,2,80),(1,3,80),(0,3,1),(1,2,1)]
def brief : List (Nat × Nat × Nat) := [(0,1,18),(2,3,18),(0,2,14),(1,3,14),(0,3,1),(1,2,1)]

theorem burst_crossings : cross static burst = 162 ∧ cross adaptive burst = 14 := by decide
theorem burst_pays : score adaptive static burst < score static static burst := by decide
theorem two_changes : moves adaptive static = 2 := by decide
theorem brief_stays : score adaptive adaptive brief < score static adaptive brief := by decide
theorem ready_capacity : ([0,1,2,3].filter adaptive).length = 2 := by decide

#print axioms no_worse_than_first
#print axioms burst_crossings
#print axioms burst_pays
#print axioms two_changes
#print axioms brief_stays
#print axioms ready_capacity

end Placement
