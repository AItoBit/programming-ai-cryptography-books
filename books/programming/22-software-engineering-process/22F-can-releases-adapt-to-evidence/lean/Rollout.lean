import Std

namespace Rollout

inductive Streak
  | none | green | red
  deriving DecidableEq

structure Gate where
  stage : Nat
  streak : Streak
  stopped : Bool
  deriving DecidableEq

def next (g : Gate) (red : Bool) : Gate :=
  if g.stopped then g
  else if red then
    if g.streak = .red then ⟨g.stage, .none, true⟩
    else ⟨g.stage, .red, false⟩
  else if g.streak = .green ∧ g.stage < 3 then
    ⟨g.stage + 1, .none, false⟩
  else ⟨g.stage, .green, false⟩

def redSignal (excessCount : Int) : Bool := decide (5 ≤ excessCount)

def impactUnits (requests share excess : Nat) : Nat := requests * share * excess

theorem stage_bounded (g : Gate) (red : Bool) (h : g.stage ≤ 3) :
    (next g red).stage ≤ 3 := by
  unfold next
  split
  · exact h
  · split
    · split <;> exact h
    · split
      · simp_all <;> omega
      · exact h

theorem stop_absorbing (g : Gate) (h : g.stopped = true) (red : Bool) :
    next g red = g := by simp [next, h]

theorem second_red_stops (g : Gate) (h : g.streak = .red) :
    (next g true).stopped = true := by
  cases g with
  | mk stage streak stopped =>
    cases stopped <;> simp_all [next]

theorem zero_share (requests excess : Nat) : impactUnits requests 0 excess = 0 := by
  simp [impactUnits]

theorem impact_monotone (requests excess low high : Nat) (h : low ≤ high) :
    impactUnits requests low excess ≤ impactUnits requests high excess := by
  unfold impactUnits
  exact Nat.mul_le_mul_right _ (Nat.mul_le_mul_left _ h)

theorem threshold_exercise : redSignal 5 = true ∧ redSignal 4 = false := by decide

theorem gate_exercise :
    next ⟨0, .none, false⟩ true = ⟨0, .red, false⟩ ∧
    next ⟨0, .red, false⟩ true = ⟨0, .none, true⟩ ∧
    next ⟨1, .green, false⟩ false = ⟨2, .none, false⟩ ∧
    next ⟨3, .green, false⟩ false = ⟨3, .green, false⟩ := by decide

theorem exposure_exercise : impactUnits 40000 5 550 = 110000000 := by decide

#print axioms stage_bounded
#print axioms stop_absorbing
#print axioms second_red_stops
#print axioms zero_share
#print axioms impact_monotone
#print axioms threshold_exercise
#print axioms gate_exercise
#print axioms exposure_exercise

end Rollout
