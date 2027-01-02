import Verified
open VerifiedPrograms

def verify (passed : Bool) (name : String) : IO Unit := do
  if !passed then throw (IO.userError ("failed: " ++ name))
  IO.println ("passed: " ++ name)

def main : IO Unit := do
  verify (reverse [1,2,2,4] == ([4,2,2,1] : List Nat)) "reverse preserves duplicates"
  verify (reverse ([] : List Nat) == []) "reverse empty"
  verify (insert 2 [1,2,4] == [1,2,2,4]) "insert visible duplicate"
  verify (insert 3 [] == [3]) "insert into empty"
  verify (search 2 (insert 2 [1,4])) "search newly inserted value"
  verify (!search 3 (reverse [1,4])) "search absent after reversal"
  verify (!search 0 []) "search empty"
  let cases : List (List Nat) := [[], [0], [3,2,1], [0,0,1,1], [2,2,2], [0,1,2,3]]
  for xs in cases do
    unless (reverse xs).length == xs.length do
      throw (IO.userError "reversal length counterexample")
    for k in List.range 5 do
      unless search k (reverse xs) == search k xs do
        throw (IO.userError "reversal membership counterexample")
  IO.println "checked 30 executed reversal-search comparisons"
