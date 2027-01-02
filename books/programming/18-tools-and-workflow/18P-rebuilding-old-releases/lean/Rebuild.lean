import Std
namespace ReleaseRebuild

structure Archive where
  payload : List UInt8
  epoch : Nat
  owner : Nat
  deriving DecidableEq

def canonical (bytes : List UInt8) (epoch : Nat) : Archive := ⟨bytes, epoch, 0⟩

theorem equal_inputs (a b : List UInt8) (t u : Nat) (p : a = b) (q : t = u) :
    canonical a t = canonical b u := by simp [p, q]

theorem different_epoch (bytes : List UInt8) (t u : Nat) (h : t ≠ u) :
    canonical bytes t ≠ canonical bytes u := by
  intro eq
  exact h (congrArg Archive.epoch eq)

theorem payload_unaffected (bytes : List UInt8) (t u : Nat) :
    (canonical bytes t).payload = (canonical bytes u).payload := rfl

theorem executable_difference (a b : List UInt8) (t : Nat) (h : a ≠ b) :
    canonical a t ≠ canonical b t := by
  intro eq
  exact h (congrArg Archive.payload eq)

theorem control_example :
    canonical [1,2] 1700000000 ≠ canonical [1,2] 1700000001 ∧
    (canonical [1,2] 1700000000).payload = (canonical [1,2] 1700000001).payload := by decide

theorem experiment_size : 3 * 2 * 2 = (12 : Nat) := by decide

#print axioms equal_inputs
#print axioms different_epoch
#print axioms payload_unaffected
#print axioms executable_difference
#print axioms control_example
#print axioms experiment_size
end ReleaseRebuild
