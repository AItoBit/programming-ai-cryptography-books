import Init
import Lean.Elab.Tactic.Omega
namespace StreamWindow

inductive Record where
  | event (timestamp : Nat)
  | mark (watermark : Nat)

structure State where
  watermark : Nat := 0
  accepted : Nat := 0
  late : Nat := 0
  history : Nat → Nat := fun _ => 0

def windowEnd (timestamp : Nat) := (timestamp / 10 + 1) * 10

def step (s : State) : Record → State
  | .mark w => { s with watermark := max s.watermark w }
  | .event t =>
    let k := windowEnd t
    if k ≤ s.watermark then { s with late := s.late + 1 }
    else { s with accepted := s.accepted + 1,
                  history := fun i => if i = k then s.history i + 1 else s.history i }

def pull (s : State) (items : List Record) := items.foldl step s

def push (s : State) (bursts : List (List Record)) := bursts.foldl pull s

theorem ingestAppend (s : State) (a b : List Record) :
    pull (pull s a) b = pull s (a ++ b) := by simp [pull, List.foldl_append]

theorem burstEquivalence (s : State) (bursts : List (List Record)) :
    push s bursts = pull s bursts.flatten := by
  induction bursts generalizing s with
  | nil => rfl
  | cons head tail ih =>
    change push (pull s head) tail = pull s (head ++ tail.flatten)
    rw [ih, ingestAppend]

theorem intervalBounds (t : Nat) : t < windowEnd t ∧ windowEnd t ≤ t + 10 := by
  unfold windowEnd
  omega

theorem lateAtEquality (s : State) (t : Nat) (h : windowEnd t = s.watermark) :
    (step s (.event t)).late = s.late + 1 := by simp [step, h]

theorem newEventCounted (s : State) (t : Nat) (h : s.watermark < windowEnd t) :
    (step s (.event t)).history (windowEnd t) = s.history (windowEnd t) + 1 := by
  simp [step, Nat.not_le.mpr h]

theorem stepMonotone (s : State) (r : Record) : s.watermark ≤ (step s r).watermark := by
  cases r with
  | mark w => exact Nat.le_max_left _ _
  | event t => simp [step]; split <;> simp

theorem closedImmutable (s : State) (r : Record) (k : Nat) (h : k ≤ s.watermark) :
    (step s r).history k = s.history k := by
  cases r with
  | mark w => rfl
  | event t =>
    by_cases ht : windowEnd t ≤ s.watermark
    · simp [step, ht]
    · have ne : k ≠ windowEnd t := by
        intro eq
        exact ht (eq ▸ h)
      simp [step, ht, ne]

theorem sealedAcrossReplay (s : State) (xs : List Record) (k : Nat) (h : k ≤ s.watermark) :
    (pull s xs).history k = s.history k := by
  induction xs generalizing s with
  | nil => rfl
  | cons r rs ih =>
    change (pull (step s r) rs).history k = s.history k
    exact (ih (step s r) (Nat.le_trans h (stepMonotone s r))).trans (closedImmutable s r k h)

def edge : List (List Record) :=
  [[.event 2,.event 7,.mark 9,.event 8,.mark 10,.event 9],[],
   [.event 10,.event 19,.event 30,.mark 20,.event 12,.event 21],
   [.mark 20,.mark 100,.event 99]]

theorem edgeOutcomes :
    let s := push {} edge
    (s.accepted,s.late,s.history 10,s.history 20,s.history 30,s.history 40) = (7,3,3,2,1,1) := by decide

def queueWords (bursts : List (List Record)) := (bursts.map List.length).foldl max 0

theorem smallQueue : 8 * queueWords edge = 48 := by decide

#print axioms ingestAppend
#print axioms burstEquivalence
#print axioms intervalBounds
#print axioms lateAtEquality
#print axioms newEventCounted
#print axioms stepMonotone
#print axioms closedImmutable
#print axioms sealedAcrossReplay
#print axioms edgeOutcomes
#print axioms smallQueue
end StreamWindow
