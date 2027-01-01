namespace Stealing
def transfer (donor receiver : Nat) : Nat × Nat :=
  if donor = 0 then (donor,receiver) else (donor-1,receiver+1)

def total (q : Nat × Nat) : Nat := q.1 + q.2

theorem workConserved (donor receiver : Nat) :
    total (transfer donor receiver) = donor+receiver := by
  unfold total transfer
  split <;> simp_all <;> omega

theorem nonemptyDonorDrops (donor receiver : Nat) (h : donor ≠ 0) :
    (transfer donor receiver).1+1 = donor := by
  simp only [transfer, if_neg h]
  omega

theorem emptyNoTask (receiver : Nat) : transfer 0 receiver = (0,receiver) := rfl

theorem exerciseSkew :
    transfer 72 8 = (71,9) ∧ total (transfer 72 8) = 80 := by decide

theorem exerciseAllAssigned :
    72+8+8+8 = 96 := by decide

#print axioms workConserved
#print axioms nonemptyDonorDrops
#print axioms emptyNoTask
#print axioms exerciseSkew
#print axioms exerciseAllAssigned
end Stealing
