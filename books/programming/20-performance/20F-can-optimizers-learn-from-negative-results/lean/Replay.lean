import Std
namespace Replay
def prioritize (preferred : α → Bool) (candidates : List α) : List α :=
  candidates.filter preferred ++ candidates.filter (fun a => !preferred a)
theorem full_membership (p : α → Bool) (cs : List α) (a : α) :
    a ∈ prioritize p cs ↔ a ∈ cs := by
  cases h : p a <;> simp [prioritize, h]
theorem full_winner (p : α → Bool) (cs : List α) (cost : α → Nat) (a : α)
    (present : a ∈ cs) (best : ∀ b ∈ cs, cost a ≤ cost b) :
    a ∈ prioritize p cs ∧ ∀ b ∈ prioritize p cs, cost a ≤ cost b := by
  constructor
  · exact (full_membership p cs a).2 present
  · intro b hb
    exact best b ((full_membership p cs b).1 hb)
theorem blacklist_sample :
    0 ∉ ([0,1] : List Nat).filter (fun i => i != 0) ∧ 5 < 8 := by decide
theorem budget_sample :
    (prioritize (fun n : Nat => n != 0) [0,1,2]).take 2 = [1,2] := rfl
theorem tie_sample :
    prioritize (fun _ : Nat => true) [0,1] = [0,1] := rfl
#print axioms full_membership
#print axioms full_winner
#print axioms blacklist_sample
#print axioms budget_sample
#print axioms tie_sample
end Replay
