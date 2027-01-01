import Init
import Lean.Elab.Tactic.Omega
namespace EditorCoordinates

structure Point where
  row : Nat
  column : Nat
  deriving DecidableEq

def advance (p : Point) (byte : Nat) : Point :=
  if byte = 10 then ⟨p.row+1,0⟩ else ⟨p.row,p.column+1⟩

def point (bytes : List Nat) : Point := bytes.foldl advance ⟨0,0⟩

def splice (source : List Nat) (start stop : Nat) (inserted : List Nat) : List Nat :=
  source.take start ++ inserted ++ source.drop stop

theorem pointAppend (left added : List Nat) :
    point (left ++ added) = added.foldl advance (point left) := by
  simp [point, List.foldl_append]

theorem spliceLength (source payload : List Nat) (start stop : Nat)
    (h : start ≤ source.length) :
    (splice source start stop payload).length =
      start + payload.length + (source.length - stop) := by
  simp [splice, Nat.min_eq_left h, Nat.add_assoc]

theorem offsetOfNewEnd (source payload : List Nat) (start : Nat)
    (h : start ≤ source.length) :
    (source.take start ++ payload).length = start + payload.length := by
  simp [Nat.min_eq_left h]

theorem pointAtNewEnd (source payload : List Nat) (start : Nat) :
    point (source.take start ++ payload) =
      payload.foldl advance (point (source.take start)) :=
  pointAppend _ _

theorem newlineReset (s : List Nat) :
    point (s ++ [10]) = ⟨(point s).row+1,0⟩ := by simp [pointAppend, advance]

theorem unicodeExample : point [195,169,10,240,159,153,130] = ⟨1,4⟩ := by decide

theorem deleteExample : splice [195,169,240,159,153,130] 2 6 [] = [195,169] := by decide

theorem insertExample :
    splice [123,125] 1 1 [10,32,32] = [123,10,32,32,125] ∧
    point ([123] ++ [10,32,32]) = ⟨1,2⟩ := by decide

#print axioms pointAppend
#print axioms spliceLength
#print axioms offsetOfNewEnd
#print axioms pointAtNewEnd
#print axioms newlineReset
#print axioms unicodeExample
#print axioms deleteExample
#print axioms insertExample
end EditorCoordinates
