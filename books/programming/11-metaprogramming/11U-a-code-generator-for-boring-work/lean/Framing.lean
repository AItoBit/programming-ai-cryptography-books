namespace Frames
def readN : Nat → List Nat → Option (List Nat × List Nat)
  | 0, rest => some ([],rest)
  | _+1, [] => none
  | n+1, x::xs => (readN n xs).map (fun (body,rest) => (x::body,rest))

def write (body : List Nat) : List Nat := body.length :: body

def decode : List Nat → Option (List Nat × List Nat)
  | [] => none
  | n::rest => readN n rest

theorem readAppend (body tail : List Nat) :
    readN body.length (body ++ tail) = some (body,tail) := by
  induction body with
  | nil => rfl
  | cons x xs ih => simp [readN,ih]

theorem frameRoundtrip (body tail : List Nat) :
    decode (write body ++ tail) = some (body,tail) := by
  exact readAppend body tail

def decodePair (bytes : List Nat) : Option ((List Nat × List Nat) × List Nat) := do
  let (a, rest) ← decode bytes
  let (b, tail) ← decode rest
  pure ((a,b),tail)

theorem pairRoundtrip (a b tail : List Nat) :
    decodePair (write a ++ write b ++ tail) = some ((a,b),tail) := by
  simp [decodePair,List.append_assoc,frameRoundtrip]

theorem exerciseEmpty : decode (write [] ++ [5,6]) = some ([],[5,6]) := frameRoundtrip [] [5,6]
theorem exerciseTruncated : decode [2,97] = none := rfl
theorem exerciseNested :
    decodePair (write [97,98] ++ write [49] ++ [7]) = some (([97,98],[49]),[7]) :=
  pairRoundtrip [97,98] [49] [7]

#print axioms readAppend
#print axioms frameRoundtrip
#print axioms pairRoundtrip
#print axioms exerciseEmpty
#print axioms exerciseTruncated
#print axioms exerciseNested
end Frames
