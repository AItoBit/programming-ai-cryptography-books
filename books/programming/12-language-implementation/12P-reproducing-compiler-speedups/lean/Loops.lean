import Lean
namespace Loops

def wrap (n : Nat) : Nat := n % (2 ^ 32)
def affine (xs : List Nat) : List Nat := xs.map (fun x => wrap (5 * x + 9))
def carry (xs : List Nat) (acc : Nat) : Nat :=
  xs.foldl (fun k x => wrap (k + x)) acc
def scan (xs : List Nat) (acc : Nat) : List Nat :=
  match xs with
  | [] => []
  | x :: more => let k := wrap (acc + x); k :: scan more k
def gather (xs indices : List Nat) : Option (List Nat) :=
  indices.mapM (fun i => xs[i]?)

theorem affine_split (xs ys : List Nat) : affine (xs ++ ys) = affine xs ++ affine ys := by
  simp [affine]

theorem scan_split (xs ys : List Nat) (acc : Nat) :
    scan (xs ++ ys) acc = scan xs acc ++ scan ys (carry xs acc) := by
  induction xs generalizing acc with
  | nil => rfl
  | cons x rest ih => simp [scan, carry, ih]

theorem small_cases :
    affine [7] = [44] ∧ scan [4294967295, 2] 0 = [4294967295, 1] ∧
    gather [4, 7] [1, 0, 1] = some [7, 4, 7] := by decide

theorem gather_rejects_bad_index : gather [4, 7] [1, 2] = none := by decide

theorem shared_additive_offset_cancels (a b h : Int) :
    (a + h) - (b + h) = a - b := by omega

#print axioms affine_split
#print axioms scan_split
#print axioms small_cases
#print axioms gather_rejects_bad_index
#print axioms shared_additive_offset_cancels

end Loops
