import Std

namespace ReviewDelay

def daySeconds : Nat := 86400

def isWeekday (day : Nat) : Bool :=
  let weekday := (day + 4) % 7
  decide (1 ≤ weekday ∧ weekday ≤ 5)

def overlap (start finish day : Nat) : Nat :=
  min finish ((day + 1) * daySeconds) - max start (day * daySeconds)

def pieces (start finish : Nat) : List (Nat × Nat) :=
  (List.range (finish / daySeconds + 1 - start / daySeconds)).map fun k =>
    let day := start / daySeconds + k
    (day, overlap start finish day)

def total (segments : List (Nat × Nat)) : Nat :=
  (segments.map Prod.snd).sum

def weekdayTotal (segments : List (Nat × Nat)) : Nat :=
  (segments.map fun (day, length) => if isWeekday day then length else 0).sum

def weekdaySeconds (start finish : Nat) : Nat := weekdayTotal (pieces start finish)

theorem weekday_le_total (segments : List (Nat × Nat)) :
    weekdayTotal segments ≤ total segments := by
  induction segments with
  | nil => decide
  | cons head tail ih =>
    cases head with
    | mk day length =>
      simp only [weekdayTotal, total, List.map_cons, List.sum_cons] at *
      split <;> omega

theorem overlap_le_elapsed (start finish day : Nat) :
    overlap start finish day ≤ finish - start := by
  unfold overlap
  have lower : start ≤ max start (day * daySeconds) := Nat.le_max_left _ _
  have upper : min finish ((day + 1) * daySeconds) ≤ finish := Nat.min_le_left _ _
  omega

theorem weekend_example :
    weekdaySeconds 756000 1015200 = 86400 ∧ 1015200 - 756000 = 259200 := by decide
theorem zero_example : weekdaySeconds 756000 756000 = 0 := by decide
theorem inside_weekend_example : weekdaySeconds 804000 854400 = 0 := by decide
theorem weekday_crossing_example : weekdaySeconds 428400 446400 = 18000 := by decide

#print axioms weekday_le_total
#print axioms overlap_le_elapsed
#print axioms weekend_example
#print axioms zero_example
#print axioms inside_weekend_example
#print axioms weekday_crossing_example

end ReviewDelay
