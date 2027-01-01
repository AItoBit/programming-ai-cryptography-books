namespace RecoveryPlans
def compile (completed : List Nat) : List Nat := completed.reverse

def remaining (completed compensated : List Nat) (effect : Nat) : Prop :=
  effect ∈ completed ∧ effect ∉ compensated

theorem completeSupport (completed : List Nat) (effect : Nat) :
    ¬ remaining completed (compile completed) effect := by
  intro h
  exact h.2 (by simpa [compile] using h.1)

theorem compiledOnlyCommitted (completed : List Nat) (effect : Nat)
    (h : effect ∈ compile completed) : effect ∈ completed := by
  simpa [compile] using h

theorem reverseRestores (completed : List Nat) :
    compile (compile completed) = completed := by simp [compile]

theorem originalAfterTwo :
    compile ([0, 1, 3].take 2) = [1, 0] := by decide

theorem extendedAfterThree :
    compile ([0, 1, 2, 3].take 3) = [2, 1, 0] := by decide

theorem legacyMiss :
    remaining [0, 1, 2] [1, 0] 2 := by
  unfold remaining
  decide

#print axioms completeSupport
#print axioms compiledOnlyCommitted
#print axioms reverseRestores
#print axioms originalAfterTwo
#print axioms extendedAfterThree
#print axioms legacyMiss
end RecoveryPlans
