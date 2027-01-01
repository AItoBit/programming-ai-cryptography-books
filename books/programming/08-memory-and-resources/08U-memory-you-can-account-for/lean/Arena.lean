namespace EditorArena

def capacity : Nat := 32
def lastEpoch : Nat := 2^64-1

structure State where
  used : Nat
  epoch : Nat
  deriving DecidableEq, Repr

structure Span where
  start : Nat
  length : Nat
  epoch : Nat
  deriving DecidableEq, Repr

def store (s : State) (n : Nat) : Option (State × Span) :=
  if 0 < n ∧ s.used + n ≤ capacity then
    some (⟨s.used+n,s.epoch⟩,⟨s.used,n,s.epoch⟩)
  else none

def live (state : State) (piece : Span) : Prop :=
  piece.epoch = state.epoch ∧ 0 < piece.length ∧
  piece.start + piece.length ≤ state.used

def reset (s : State) : Option State :=
  if s.epoch < lastEpoch then some ⟨0,s.epoch+1⟩ else none

theorem storeSpecification (s t : State) (n : Nat) (span : Span)
    (success : store s n = some (t,span)) :
    t.used ≤ capacity ∧ t.used = s.used + n ∧
    span.start = s.used ∧ live t span := by
  unfold store at success
  split at success
  next accepted =>
    simp only [Option.some.injEq, Prod.mk.injEq] at success
    obtain ⟨ht, hs⟩ := success
    subst t
    subst span
    exact ⟨accepted.2,rfl,rfl,rfl,accepted.1,Nat.le_refl _⟩
  next => cases success

theorem earlierDisjoint (s t : State) (old new : Span) (n : Nat)
    (valid : live s old) (success : store s n = some (t,new)) :
    old.start + old.length ≤ new.start := by
  have result := storeSpecification s t n new success
  rw [result.2.2.1]
  exact valid.2.2

theorem rejectOverlarge (s : State) (n : Nat) (beyond : capacity < s.used + n) :
    store s n = none := by
  simp [store, Nat.not_le_of_gt beyond]

theorem restoreCapacity (s : State) (headroom : s.epoch < lastEpoch) :
    reset s = some ⟨0,s.epoch+1⟩ ∧ capacity - (0 : Nat) = capacity := by
  simp [reset, headroom]

theorem oldSpanExpired (s : State) (piece : Span)
    (valid : live s piece) (newUsed : Nat) :
    ¬live ⟨newUsed,s.epoch+1⟩ piece := by
  intro again
  have oldEpoch := valid.1
  have newEpoch := again.1
  change piece.epoch = s.epoch + 1 at newEpoch
  omega

theorem exerciseMap :
    store ⟨0,0⟩ 5 = some (⟨5,0⟩,⟨0,5,0⟩) ∧
    store ⟨5,0⟩ 1 = some (⟨6,0⟩,⟨5,1,0⟩) ∧ capacity - 6 = 26 := by decide

theorem exerciseReset :
    reset ⟨6,0⟩ = some ⟨0,1⟩ ∧
    store ⟨0,1⟩ capacity = some (⟨32,1⟩,⟨0,32,1⟩) ∧
    ¬ live ⟨32,1⟩ ⟨0,5,0⟩ := by
  refine ⟨by decide, by decide, ?_⟩
  exact oldSpanExpired ⟨6,0⟩ ⟨0,5,0⟩ ⟨rfl,by decide,by decide⟩ 32

theorem exerciseReject :
    store ⟨6,0⟩ 0 = none ∧ store ⟨6,0⟩ 27 = none ∧
    reset ⟨32,lastEpoch⟩ = none := by decide

#print axioms storeSpecification
#print axioms earlierDisjoint
#print axioms rejectOverlarge
#print axioms restoreCapacity
#print axioms oldSpanExpired
#print axioms exerciseMap
#print axioms exerciseReset
#print axioms exerciseReject
end EditorArena
