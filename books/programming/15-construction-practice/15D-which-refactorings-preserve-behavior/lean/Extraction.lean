import Std

namespace Extraction

inductive Op where
  | add (n : UInt32)
  | multiply (n : UInt32)

inductive Statement where
  | localUpdate (op : Op)
  | earlyReturn (n : UInt32)
  | throwing
  | outerWrite
  | conditionalExit

def step (value : UInt32) : Op → UInt32
  | .add n => value + n
  | .multiply n => value * n

def run : List Op → UInt32 → UInt32
  | [], value => value
  | op :: rest, value => run rest (step value op)

def check : List Statement → Option (List Op)
  | [] => some []
  | .localUpdate op :: rest => (check rest).map (op :: ·)
  | _ => none

def inlineCaller (region : List Statement) (value : UInt32) : Option UInt32 :=
  match region with
  | [] => some (value * 3)
  | .localUpdate op :: rest => inlineCaller rest (step value op)
  | .earlyReturn n :: _ => some n
  | _ => none

def extractedCaller (ops : List Op) (value : UInt32) : UInt32 :=
  run ops value * 3

theorem run_append (left right : List Op) (value : UInt32) :
    run (left ++ right) value = run right (run left value) := by
  induction left generalizing value with
  | nil => rfl
  | cons op rest ih =>
    exact ih (step value op)

theorem extraction_preserves (region : List Statement) (ops : List Op)
    (value : UInt32) (accepted : check region = some ops) :
    inlineCaller region value = some (extractedCaller ops value) := by
  induction region generalizing ops value with
  | nil =>
    have equal : [] = ops := Option.some.inj accepted
    subst ops
    rfl
  | cons stmt rest ih =>
    cases stmt with
    | localUpdate op =>
      cases h : check rest with
      | none => simp [check, h] at accepted
      | some tail =>
        have equal : op :: tail = ops := by simpa [check, h] using accepted
        subst ops
        exact ih tail (step value op) h
    | earlyReturn n => simp [check] at accepted
    | throwing => simp [check] at accepted
    | outerWrite => simp [check] at accepted
    | conditionalExit => simp [check] at accepted

theorem early_return_rejected (n : UInt32) (tail : List Statement) :
    check (.earlyReturn n :: tail) = none := rfl

theorem trace_solution :
    extractedCaller [.multiply 2, .add 1] (4 + 2) = 39 := by decide

theorem empty_solution :
    extractedCaller [] (4 + 2) = 18 := by decide

theorem wrap_solution :
    extractedCaller [.add 1] 2147483647 = 2147483648 := by decide

theorem return_solution :
    inlineCaller [.earlyReturn 5] 0 ≠ some ((5 : UInt32) * 3) := by decide

#print axioms run_append
#print axioms extraction_preserves
#print axioms early_return_rejected
#print axioms trace_solution
#print axioms empty_solution
#print axioms wrap_solution
#print axioms return_solution

end Extraction
