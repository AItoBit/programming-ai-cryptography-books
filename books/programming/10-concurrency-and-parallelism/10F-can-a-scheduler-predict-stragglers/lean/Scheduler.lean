namespace Stragglers
def predictedMean (total samples fallback : Nat) : Nat :=
  if samples = 0 then fallback else total / samples

def choose (overdue : Bool) (oldest estimated : Nat) : Nat :=
  if overdue then oldest else estimated

def startAt (arrival available : Nat) : Nat := max arrival available
def finishAt (arrival available duration : Nat) : Nat := startAt arrival available + duration

theorem noAnticipation (arrival available : Nat) : arrival ≤ startAt arrival available := by
  unfold startAt
  omega

theorem noOverlap (arrival available : Nat) : available ≤ startAt arrival available := by
  unfold startAt
  omega

theorem positiveDuration (arrival available duration : Nat) (h : duration>0) :
    startAt arrival available < finishAt arrival available duration := by
  unfold finishAt
  omega

theorem agedWins (oldest estimated : Nat) : choose true oldest estimated = oldest := rfl

theorem exerciseFit :
    predictedMean 17 5 0 = 3 ∧ predictedMean 0 0 8 = 8 := by decide

theorem exerciseAvailability :
    startAt 500 510 = 510 ∧ finishAt 500 510 7 = 517 := by decide

theorem exerciseAging : choose (decide (24 ≤ 24)) 2 9 = 2 := by decide

#print axioms noAnticipation
#print axioms noOverlap
#print axioms positiveDuration
#print axioms agedWins
#print axioms exerciseFit
#print axioms exerciseAvailability
#print axioms exerciseAging
end Stragglers
