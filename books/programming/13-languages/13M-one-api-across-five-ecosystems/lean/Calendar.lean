import Lean
namespace Calendar

def localMinute (utc offset : Int) : Int := utc + offset
inductive Observation where | ok | badRecord | missing | deadline | transport
def status : Observation → Nat
  | .ok => 0
  | .badRecord => 65
  | .missing => 69
  | .deadline => 75
  | .transport => 74

theorem offset_roundtrip (utc offset : Int) : localMinute utc offset - offset = utc := by
  simp [localMinute]
theorem repeated_hour : localMinute 330 (-240) = localMinute 390 (-300) ∧ (330 : Int) ≠ 390 := by decide
theorem skipped_hour : localMinute 421 (-240) - localMinute 419 (-300) = 62 := by decide
theorem quarter_hour : localMinute 0 345 = 345 := by decide
theorem typed_failures : status .deadline ≠ status .missing ∧ status .badRecord ≠ status .transport := by decide

#print axioms offset_roundtrip
#print axioms repeated_hour
#print axioms skipped_hour
#print axioms quarter_hour
#print axioms typed_failures
end Calendar
