namespace BatchRename

inductive PairState where
  | source | target | both | neither
  deriving DecidableEq, Repr

def advance : PairState → Option PairState
  | .source | .target => some .target
  | .both | .neither => none

def replay : List PairState → Option (List PairState)
  | [] => some []
  | pair :: rest => do
    let done ← advance pair
    let remainder ← replay rest
    pure (done :: remainder)

def interrupted (renamed pending : Nat) : List PairState :=
  List.replicate renamed .target ++ List.replicate pending .source

theorem advanceForm (source target : PairState)
    (h : advance source = some target) : target = .target := by
  cases source <;> simp [advance] at h <;> exact h.symm

theorem replayTarget (count : Nat) :
    replay (List.replicate count .target) = some (List.replicate count .target) := by
  induction count with
  | zero => rfl
  | succ n ih => simp [List.replicate_succ, replay, advance, ih]

theorem recoverSources (count : Nat) :
    replay (List.replicate count .source) = some (List.replicate count .target) := by
  induction count with
  | zero => rfl
  | succ n ih => simp [List.replicate_succ, replay, advance, ih]

theorem recoverPrefix (renamed pending : Nat) :
    replay (interrupted renamed pending) =
      some (List.replicate (renamed + pending) .target) := by
  induction renamed with
  | zero => simpa [interrupted] using recoverSources pending
  | succ n ih =>
    simp only [interrupted] at ih ⊢
    rw [Nat.succ_add, List.replicate_succ, List.replicate_succ]
    simp [replay, advance, ih]

theorem rejectConflict (rest : List PairState) :
    replay (.both :: rest) = none := rfl

theorem exerciseAfterFirst :
    replay (interrupted 1 2) = some [.target, .target, .target] := by decide

theorem exerciseRetryComplete :
    replay [.target, .target, .target] = some [.target, .target, .target] := by decide

theorem exerciseRejectConflict :
    replay [.target, .both, .source] = none := by decide

#print axioms advanceForm
#print axioms replayTarget
#print axioms recoverSources
#print axioms recoverPrefix
#print axioms rejectConflict
#print axioms exerciseAfterFirst
#print axioms exerciseRetryComplete
#print axioms exerciseRejectConflict

end BatchRename
