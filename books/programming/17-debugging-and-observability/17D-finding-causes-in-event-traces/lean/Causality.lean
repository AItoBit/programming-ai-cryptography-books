import Std
namespace TraceIntervention

structure Situation where
  shared : Bool
  localFault : Bool
  noise : Bool

def warning (u : Situation) : Bool := u.shared || u.noise
def busy (u : Situation) : Bool := u.shared || u.localFault

def forkGraph (u : Situation) (setWarning setBusy : Option Bool) : Bool × Bool × Bool :=
  let w := setWarning.getD (warning u)
  let b := setBusy.getD (busy u)
  (w, b, b)

def chainGraph (shared : Bool) (setWarning : Option Bool) : Bool × Bool × Bool :=
  let w := setWarning.getD shared
  (w, w, w)

theorem warning_irrelevant (u : Situation) (value : Bool) :
    (forkGraph u (some value) none).2.2 = (forkGraph u none none).2.2 := rfl

theorem busy_prevents (u : Situation) :
    (forkGraph u none (some false)).2.2 = false := rfl

theorem shared_removal_leaves_local (localFault noise : Bool) :
    (forkGraph ⟨false, localFault, noise⟩ none none).2.2 = localFault := by
  simp [forkGraph, busy]

theorem both_inputs_removed (noise : Bool) :
    (forkGraph ⟨false, false, noise⟩ none none).2.2 = false := rfl

theorem observational_agreement (shared : Bool) :
    forkGraph ⟨shared, false, false⟩ none none = chainGraph shared none := by
  cases shared <;> rfl

theorem intervention_disagreement :
    forkGraph ⟨true, false, false⟩ (some false) none = (false, true, true) ∧
    chainGraph true (some false) = (false, false, false) := by decide

theorem dual_source_witness :
    (forkGraph ⟨true, true, false⟩ none none).2.2 = true ∧
    (forkGraph ⟨false, true, false⟩ none none).2.2 = true ∧
    (forkGraph ⟨false, false, false⟩ none none).2.2 = false := by decide

theorem warning_in_last_band (q w : Nat) (hq : q ≤ 20) :
    300 + q < 400 + w := by omega

#print axioms warning_irrelevant
#print axioms busy_prevents
#print axioms shared_removal_leaves_local
#print axioms both_inputs_removed
#print axioms observational_agreement
#print axioms intervention_disagreement
#print axioms dual_source_witness
#print axioms warning_in_last_band
end TraceIntervention
