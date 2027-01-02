import Std
namespace Redaction
inductive Diagnostic where
  | retry | invalid | limit
  deriving DecidableEq
structure Row where
  event : Nat
  diagnostic : Option Diagnostic
  correlation : Option Nat
  privateId : String
  message : String
structure Record where
  event : Nat
  diagnostic : Option Diagnostic
  correlation : Option Nat
  deriving DecidableEq
def project (review : Bool) (row : Row) : Record :=
  ⟨row.event, if review then row.diagnostic else none,
    if review then row.correlation else none⟩
theorem private_invariance (mode : Bool) (r : Row) (id msg : String) :
    project mode {r with privateId := id, message := msg} = project mode r := rfl
theorem minimal_drops (r : Row) :
    (project false r).diagnostic = none ∧ (project false r).correlation = none :=
  ⟨rfl,rfl⟩
theorem review_preserves (r : Row) :
    (project true r).diagnostic = r.diagnostic ∧ (project true r).correlation = r.correlation :=
  ⟨rfl,rfl⟩
theorem absent_not_invented (mode : Bool) (r : Row) (h : r.correlation = none) :
    (project mode r).correlation = none := by cases mode <;> simp [project,h]
theorem samples :
    project true ⟨0, some .retry, some 1, "person", "message"⟩ =
      ⟨0, some .retry, some 1⟩ := rfl
#print axioms private_invariance
#print axioms minimal_drops
#print axioms review_preserves
#print axioms absent_not_invented
#print axioms samples
end Redaction
