import Std

namespace DebuggerLab

def recursiveSum : Nat → Nat
  | 0 => 0
  | n + 1 => recursiveSum n + (n + 1)

def unwind : List Nat → Nat → Nat
  | [], value => value
  | n :: rest, value => unwind rest (value + n)

theorem unwind_append (a b : List Nat) (value : Nat) :
    unwind (a ++ b) value = unwind b (unwind a value) := by
  induction a generalizing value with
  | nil => rfl
  | cons n rest ih => exact ih (value + n)

theorem saved_caller_contributes (n : Nat) (rest : List Nat) (value : Nat) :
    unwind (n :: rest) value = unwind rest value + n := by
  induction rest generalizing value with
  | nil => rfl
  | cons m tail ih =>
    change unwind tail ((value + n) + m) = unwind tail (value + m) + n
    rw [show (value + n) + m = (value + m) + n by omega]
    exact ih (value + m)

theorem positive_caller_matters (n : Nat) (rest : List Nat) (value : Nat) (h : 0 < n) :
    unwind rest value < unwind (n :: rest) value := by
  rw [saved_caller_contributes]
  omega

def steps (n : Nat) := 4 * n + 2

theorem trace_growth (n : Nat) : steps (n + 1) = steps n + 4 := by
  unfold steps
  omega

theorem stopped_add : unwind [2] 1 = 3 := rfl
theorem traced_outputs : recursiveSum 3 = 6 ∧ unwind [2, 3] 1 = 6 ∧ unwind [3] 1 = 4 := by decide
theorem zero_case : recursiveSum 0 = 0 ∧ steps 0 = 2 := by decide

#print axioms unwind_append
#print axioms saved_caller_contributes
#print axioms positive_caller_matters
#print axioms trace_growth
#print axioms stopped_add
#print axioms traced_outputs
#print axioms zero_case
end DebuggerLab
