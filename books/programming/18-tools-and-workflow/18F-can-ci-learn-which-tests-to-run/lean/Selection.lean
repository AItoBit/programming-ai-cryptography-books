import Std
namespace SelectionReplay

def historical (cutoff step : Nat) : Bool := decide (step ≤ cutoff)
def missed (fails chosen : Bool) : Bool := fails && !chosen

theorem later_excluded (cutoff step : Nat) (h : cutoff < step) :
    historical cutoff step = false := by simp [historical, Nat.not_le.mpr h]

theorem fallback_subset (fails narrow broader : Bool)
    (h : narrow = true → broader = true) :
    missed fails broader = true → missed fails narrow = true := by
  cases fails <;> cases narrow <;> cases broader <;> simp [missed] at *

theorem unknown_path : missed true false = true ∧ missed true true = false := by decide
theorem no_failure : ∀ selected, missed false selected = false := by intro x; rfl

def cpuSaved (full selected : Nat) : Nat := full - selected

theorem savings_positive (full selected : Nat) (h : selected < full) :
    0 < cpuSaved full selected := by unfold cpuSaved; omega

theorem rate_witness : cpuSaved 120000000000 60000000000 = 60000000000 := by decide

#print axioms later_excluded
#print axioms fallback_subset
#print axioms unknown_path
#print axioms no_failure
#print axioms savings_positive
#print axioms rate_witness
end SelectionReplay
