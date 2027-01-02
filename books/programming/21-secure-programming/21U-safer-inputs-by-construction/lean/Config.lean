import Std
namespace Config
def field (lo hi fallback : Nat) : Option Nat → Option Nat
  | none => some fallback
  | some v => if lo ≤ v ∧ v ≤ hi then some v else none
theorem default_policy (lo hi d : Nat) : field lo hi d none = some d := rfl
theorem explicit_bounded (lo hi d v out : Nat) (ok : field lo hi d (some v) = some out) :
    lo ≤ out ∧ out ≤ hi := by
  change (if lo ≤ v ∧ v ≤ hi then some v else none) = some out at ok
  by_cases h : lo ≤ v ∧ v ≤ hi
  · have equal : v = out := by simpa [h] using ok
    simpa [← equal] using h
  · simp [h] at ok
theorem explicit_rejected (lo hi d v : Nat) (bad : ¬ (lo ≤ v ∧ v ≤ hi)) :
    field lo hi d (some v) = none := by simp [field, bad]
theorem port_edges :
    field 1024 65535 8080 (some 1024) = some 1024 ∧
    field 1024 65535 8080 (some 65535) = some 65535 ∧
    field 1024 65535 8080 (some 65536) = none := by decide
theorem worker_edges :
    field 1 32 4 (some 1) = some 1 ∧ field 1 32 4 (some 32) = some 32 ∧
    field 1 32 4 (some 0) = none ∧ field 1 32 4 (some 33) = none := by decide
inductive Fault where
  | encoding | syntax | unknown | duplicate | label
def diagnostic (f : Fault) (_ : List UInt8) : String :=
  match f with
  | .encoding => "ERR encoding"
  | .syntax => "ERR bad-line"
  | .unknown => "ERR unknown-key"
  | .duplicate => "ERR duplicate"
  | .label => "ERR label"
theorem omits_raw (f : Fault) (a b : List UInt8) : diagnostic f a = diagnostic f b := rfl
#print axioms default_policy
#print axioms explicit_bounded
#print axioms explicit_rejected
#print axioms port_edges
#print axioms worker_edges
#print axioms omits_raw
end Config
