namespace TensorPrefetch

def prediction (first prior current : Nat) : Option Nat :=
  if first = current ∧ prior ≠ current then some prior else none

def exposed (copy compute : Nat) : Nat := copy - compute

def waiting (demand badCopy compute : Nat) : Nat :=
  demand + exposed badCopy compute

def covered (copy compute : Nat) : Nat := min copy compute

theorem predictionNeverCurrent (a b c guess : Nat)
    (accept : prediction a b c = some guess) : guess ≠ c := by
  unfold prediction at accept
  split at accept
  next h =>
    have equal : b = guess := Option.some.inj accept
    simpa [← equal] using h.2
  next h => cases accept

theorem noStallWhenCovered (copy compute : Nat) (enough : copy ≤ compute) :
    exposed copy compute = 0 := by
  unfold exposed
  omega

theorem splitCopy (copy compute : Nat) :
    covered copy compute + exposed copy compute = copy := by
  unfold covered exposed
  omega

theorem waitingNeverImprovesMiss (demand copy compute : Nat) :
    demand ≤ waiting demand copy compute := by
  unfold waiting
  omega

theorem slowerOnMiss (demand copy compute : Nat) (late : compute < copy) :
    demand < waiting demand copy compute := by
  unfold waiting exposed
  omega

def slot (active : Bool) : Bool := !active

theorem separateSlot (active : Bool) : slot active ≠ active := by
  cases active <;> decide

theorem swapRestores (active : Bool) : slot (slot active) = active := by
  cases active <;> decide

theorem exercisePredict :
    prediction 0 1 0 = some 1 ∧ prediction 0 1 2 = none ∧
    prediction 2 2 2 = none := by decide

theorem exerciseWarmHit :
    exposed 34 7 = 27 ∧ covered 34 7 = 7 ∧ exposed 18 11 = 7 := by decide

theorem exerciseWrongCopy :
    waiting 67 34 7 = 94 ∧ 67 < waiting 67 34 7 := by decide

#print axioms predictionNeverCurrent
#print axioms noStallWhenCovered
#print axioms splitCopy
#print axioms waitingNeverImprovesMiss
#print axioms slowerOnMiss
#print axioms separateSlot
#print axioms swapRestores
#print axioms exercisePredict
#print axioms exerciseWarmHit
#print axioms exerciseWrongCopy

end TensorPrefetch
