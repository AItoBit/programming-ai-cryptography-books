import Init
import Lean.Elab.Tactic.Omega

namespace ArchitectureReplay

def modulus : Nat := 2^64
def wrap (a : Nat) : Nat := a % modulus

def workload (acc : Nat) : List Nat → Nat
  | [] => wrap acc
  | x::xs => workload (wrap (acc+x)) xs

def loopCount : List Nat → Nat
  | [] => 0
  | _::xs => 5 + loopCount xs

def regionCount (storeFirst : Bool) (xs : List Nat) : Nat :=
  (if storeFirst then 1 else 0) + loopCount xs + 1

structure Observation where
  sum : Nat
  beforeLast : Nat
  remaining : Nat
  last : Nat
  deriving DecidableEq

def observe (acc : Nat) (xs : List Nat) : Observation :=
  ⟨workload acc xs, workload acc xs.dropLast, 0, xs.getLast?.getD 0⟩

theorem wrappedSum (acc : Nat) (xs : List Nat) :
    workload acc xs = wrap (acc + xs.sum) := by
  induction xs generalizing acc with
  | nil => simp [workload]
  | cons x xs ih => simp [workload, ih, wrap, Nat.add_assoc]

theorem loopCountLength (xs : List Nat) : loopCount xs = 5 * xs.length := by
  induction xs with
  | nil => rfl
  | cons x xs ih => simp [loopCount, ih, Nat.mul_add, Nat.add_comm]

theorem regionFormula (first : Bool) (xs : List Nat) :
    regionCount first xs = 5 * xs.length + (if first then 1 else 0) + 1 := by
  simp [regionCount, loopCountLength, Nat.add_comm]

theorem zeroCase : observe 0 [3,1,4,1,5] = ⟨14,9,0,5⟩ ∧
    regionCount false [3,1,4,1,5] = 26 := by decide

theorem wrapCase : observe (modulus-1) [1,0,0,0,0] = ⟨0,0,0,0⟩ ∧
    regionCount false [1,0,0,0,0] = 26 := by decide

theorem storeCase : observe 9 [9,1,4,1,5] = ⟨29,24,0,5⟩ ∧
    regionCount true [9,1,4,1,5] = 27 := by decide

def prepared (firstStore : Bool) (acc : Nat) (xs : List Nat) : List Nat :=
  match xs with
  | [] => []
  | x::tail => (if firstStore then acc else x)::tail

theorem stateDoesNotFixCounter :
    observe 3 (prepared false 3 [3,1,4,1,5]) =
      observe 3 (prepared true 3 [3,1,4,1,5]) ∧
    regionCount false [3,1,4,1,5] ≠ regionCount true [3,1,4,1,5] := by decide

theorem equalCountsCanHideState :
    regionCount false [3,1,4,1,5] = regionCount false [1,0,0,0,0] ∧
    observe 0 [3,1,4,1,5] ≠ observe (modulus-1) [1,0,0,0,0] := by decide

#print axioms wrappedSum
#print axioms loopCountLength
#print axioms regionFormula
#print axioms zeroCase
#print axioms wrapCase
#print axioms storeCase
#print axioms stateDoesNotFixCounter
#print axioms equalCountsCanHideState

end ArchitectureReplay
