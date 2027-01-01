namespace Images
inductive Outcome where
  | metadata (width height : Nat)
  | invalid
  | missing
  deriving DecidableEq
structure Input where
  id : Nat
  path : String
  decoded : Outcome
  deriving DecidableEq

def label (job : Input) : Nat × Outcome := (job.id,job.decoded)
def output (jobs : List Input) : List (Nat × Outcome) := jobs.map label
def key (job : Input) : Nat := job.id

theorem outputKeys (jobs : List Input) :
    (output jobs).map Prod.fst = jobs.map key := by
  induction jobs <;> simp_all [output, label, key]

theorem keyPermutation (left right : List Input) (schedule : left.Perm right) :
    ((output left).map Prod.fst).Perm ((output right).map Prod.fst) := by
  rw [outputKeys, outputKeys]
  exact schedule.map key

theorem uniqueIdentities (jobs : List Input) (unique : (jobs.map key).Nodup) :
    ((output jobs).map Prod.fst).Nodup := by rwa [outputKeys]

theorem inputBacklogBound (running queued workers : Nat)
    (workersBound : running ≤ workers) (queueBound : queued ≤ 2*workers) :
    running + queued ≤ 3*workers := by omega

def sample : List Input :=
  [⟨0,"card.png",.metadata 4 9⟩,⟨1,"card.png",.metadata 4 9⟩,⟨2,"missing.png",.missing⟩]

theorem exerciseDuplicate :
    output sample = [(0,.metadata 4 9),(1,.metadata 4 9),(2,.missing)] := rfl

theorem exerciseEmpty : output [] = [] := rfl
theorem exerciseTwoWorkers : 2 + 2*2 = 6 := by decide

#print axioms outputKeys
#print axioms keyPermutation
#print axioms uniqueIdentities
#print axioms inputBacklogBound
#print axioms exerciseDuplicate
#print axioms exerciseEmpty
#print axioms exerciseTwoWorkers
end Images
