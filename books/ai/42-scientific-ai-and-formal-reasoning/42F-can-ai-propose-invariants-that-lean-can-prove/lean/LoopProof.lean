import Init

namespace Invariant42

structure State where
  i : Int
  x : Int
  y : Int
  deriving DecidableEq, Repr

def atHead (step : State → State) : Nat → State → State
  | 0, s => s
  | k + 1, s => step (atHead step k s)

structure Problem where
  initial : Int → State
  advance : State → State
  goal : Int → State → Prop

def Initialization (p : Problem) (inv : Int → State → Prop) : Prop :=
  ∀ n : Int, 0 ≤ n → inv n (p.initial n)

def Preservation (p : Problem) (inv : Int → State → Prop) : Prop :=
  ∀ (n : Int) (s : State), 0 ≤ s.i → s.i < n →
    inv n s → inv n (p.advance s)

def Exit (p : Problem) (inv : Int → State → Prop) : Prop :=
  ∀ (n : Int) (s : State), 0 ≤ n → s.i = n → inv n s → p.goal n s

structure Certificate (p : Problem) (inv : Int → State → Prop) : Prop where
  initial : Initialization p inv
  preserve : Preservation p inv
  exit : Exit p inv

theorem iterationIndex (p : Problem) (n : Int)
    (start : (p.initial n).i = 0)
    (next : ∀ s, (p.advance s).i = s.i + 1) (k : Nat) :
    (atHead p.advance k (p.initial n)).i = (k : Int) := by
  induction k with
  | zero => exact start
  | succ k ih =>
    rw [atHead, next, ih]
    omega

theorem invariantAtHead (p : Problem) (inv : Int → State → Prop)
    (cert : Certificate p inv) (n : Nat)
    (start : (p.initial (n : Int)).i = 0)
    (next : ∀ s, (p.advance s).i = s.i + 1)
    (k : Nat) (within : k ≤ n) :
    inv (n : Int) (atHead p.advance k (p.initial (n : Int))) := by
  induction k with
  | zero => exact cert.initial n (by omega)
  | succ k ih =>
    change inv (n : Int) (p.advance (atHead p.advance k (p.initial (n : Int))))
    have index := iterationIndex p n start next k
    exact cert.preserve n _ (by omega) (by omega) (ih (by omega))

theorem certifiedExit (p : Problem) (inv : Int → State → Prop)
    (cert : Certificate p inv) (n : Nat)
    (start : (p.initial (n : Int)).i = 0)
    (next : ∀ s, (p.advance s).i = s.i + 1) :
    p.goal (n : Int) (atHead p.advance n (p.initial (n : Int))) :=
  cert.exit n _ (by omega) (iterationIndex p n start next n)
    (invariantAtHead p inv cert n start next n (Nat.le_refl n))

def delayed (i : Int) : Int := if i < 2 then 0 else i - 2

theorem delayedStep (i : Int) :
    delayed (i + 1) = delayed i + (if 2 ≤ i then 1 else 0) := by
  unfold delayed
  by_cases h : 2 ≤ i
  · have first : ¬ i + 1 < 2 := by omega
    have second : ¬ i < 2 := by omega
    simp [h, first, second]
    omega
  · by_cases atBoundary : i + 1 < 2
    · have earlier : i < 2 := by omega
      simp [h, atBoundary, earlier]
    · have earlier : i < 2 := by omega
      simp [h, atBoundary, earlier]
      omega

def branchExample : Problem where
  initial := fun _ => ⟨0, 0, 0⟩
  advance := fun s => ⟨s.i + 1, s.x + 1 + (if 2 ≤ s.i then 1 else 0), 0⟩
  goal := fun n s => s.x = n + delayed n

def branchInvariant (_ : Int) (s : State) : Prop :=
  s.x = s.i + delayed s.i

theorem branchCertificate : Certificate branchExample branchInvariant where
  initial := by intro n hn; rfl
  preserve := by
    intro n s hlo hhi h
    change s.x = s.i + delayed s.i at h
    change s.x + 1 + (if 2 ≤ s.i then 1 else 0) = (s.i + 1) + delayed (s.i + 1)
    rw [delayedStep]
    omega
  exit := by
    intro n s hn hi h
    change s.x = s.i + delayed s.i at h
    change s.x = n + delayed n
    rw [hi] at h
    exact h

theorem branchCorrect (n : Nat) :
    branchExample.goal (n : Int) (atHead branchExample.advance n (branchExample.initial n)) :=
  certifiedExit branchExample branchInvariant branchCertificate n (by rfl) (by intro s; rfl)

theorem shortTracesMislead :
    (atHead branchExample.advance 2 (branchExample.initial 2)).x = 2 ∧
    (atHead branchExample.advance 3 (branchExample.initial 3)).x = 4 := by decide

theorem noAffineSlope (m b : Int)
    (zero : 0 = m * 0 + b) (one : 1 = m * 1 + b) :
    (4 : Int) ≠ m * 3 + b := by
  simp at zero one
  omega

def worked : Problem where
  initial := fun n => ⟨0, 2 * n + 1, 0⟩
  advance := fun s => ⟨s.i + 1, s.x - 3, s.y + 4⟩
  goal := fun n s => s.x = 1 - n

def workedInvariant (n : Int) (s : State) : Prop :=
  s.x = 2 * n + 1 - 3 * s.i

theorem workedCertificate : Certificate worked workedInvariant where
  initial := by intro n hn; simp [worked, workedInvariant]
  preserve := by
    intro n s hlo hhi h
    simp [worked, workedInvariant] at *
    omega
  exit := by
    intro n s hn hi h
    simp [worked, workedInvariant] at *
    omega

theorem workedCorrect (n : Nat) :
    worked.goal n (atHead worked.advance n (worked.initial n)) :=
  certifiedExit worked workedInvariant workedCertificate n (by rfl) (by intro s; rfl)

theorem workedTrace :
    (atHead worked.advance 3 (worked.initial 3)).x = -2 ∧
    (atHead worked.advance 0 (worked.initial 0)).x = 1 := by decide

theorem negatives :
    ¬ worked.goal 3 ⟨3, 0, 12⟩ ∧
    (worked.initial 3).x ≠ 2 * 3 + 2 ∧
    (worked.advance (worked.initial 3)).x ≠ 2 * 3 + 1 - 2 := by
  simp [worked]

def WithinBudget (position budget : Nat) : Prop := 0 < position ∧ position ≤ budget

theorem budgetMonotone {position budget larger : Nat} (le : budget ≤ larger)
    (success : WithinBudget position budget) : WithinBudget position larger :=
  ⟨success.1, Nat.le_trans success.2 le⟩

theorem noBudgetWithoutCertificate (budget : Nat) : ¬ WithinBudget 0 budget :=
  fun h => (Nat.lt_irrefl 0) h.1

#print axioms iterationIndex
#print axioms invariantAtHead
#print axioms certifiedExit
#print axioms delayedStep
#print axioms branchCertificate
#print axioms branchCorrect
#print axioms shortTracesMislead
#print axioms noAffineSlope
#print axioms workedCertificate
#print axioms workedCorrect
#print axioms workedTrace
#print axioms negatives
#print axioms budgetMonotone
#print axioms noBudgetWithoutCertificate

end Invariant42
