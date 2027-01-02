import Std
namespace TraceSampling

def keep (period id : Nat) : Bool := decide (0 < period ∧ id % period = 0)

theorem disabled (id : Nat) : keep 0 id = false := by simp [keep]

theorem nested_period (id : Nat) (s : keep 16 id = true) : keep 4 id = true := by
  simp [keep] at s ⊢
  omega

def recorded (n p : Nat) : Nat :=
  if n = 0 ∨ p = 0 then 0 else (n - 1) / p + 1

theorem recorded_bounded (n p : Nat) : recorded n p ≤ n := by
  cases n with
  | zero => simp [recorded]
  | succ n =>
    by_cases h : p = 0
    · simp [recorded, h]
    · have bound := Nat.div_le_self n p
      simp [recorded, h]
      omega

theorem counts_exercise :
    recorded 12000 0 = 0 ∧ recorded 12000 1 = 12000 ∧
    recorded 12000 4 = 3000 ∧ recorded 12000 16 = 750 := by decide

theorem partial_window :
    ((List.range 17).filter (keep 4)).length = 5 ∧ recorded 17 4 = 5 := by decide

def rank95 (n : Nat) := (95 * n + 99) / 100

theorem rank_exercise : rank95 20 = 19 := by decide

def step (x : Nat) := (17*x+23) % 1000003

theorem arithmetic_step_range (x : Nat) : step x < 1000003 :=
  Nat.mod_lt _ (by decide)

theorem arithmetic_exercise : step 3 = 74 := by decide

#print axioms disabled
#print axioms nested_period
#print axioms recorded_bounded
#print axioms counts_exercise
#print axioms partial_window
#print axioms rank_exercise
#print axioms arithmetic_step_range
#print axioms arithmetic_exercise
end TraceSampling
