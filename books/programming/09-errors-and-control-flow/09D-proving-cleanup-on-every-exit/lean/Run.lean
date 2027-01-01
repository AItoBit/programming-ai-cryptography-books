import Cleanup
open Cleanup

def terms : Nat → List Cmd
  | 0 => [.skip, .throw 1]
  | n + 1 =>
    let smaller := terms n
    [.skip, .throw 1]
      ++ smaller.flatMap (fun x => [.usingResource 0 x, .usingResource 1 x])
      ++ smaller.flatMap (fun x => smaller.flatMap (fun y => [.next x y, .handle x y]))

def main : IO Unit := do
  let corpus := terms 2
  unless corpus.length == 422 do throw (IO.userError "unexpected corpus size")
  let liveStacks : List (List Nat) := [[], [0], [1, 0]]
  let mut rows := ["term,stack_index,events,outcome_code,restored"]
  for (term, index) in corpus.zipIdx do
    let report := eval term
    for (stack, stackIndex) in liveStacks.zipIdx do
      unless walk report.events stack == some stack do
        throw (IO.userError ("unbalanced term " ++ toString index))
      let outcome := match report.outcome with
        | .normal => "normal"
        | .raised code => toString code
      rows := (toString index ++ "," ++ toString stackIndex ++ "," ++
        toString report.events.length ++ "," ++ outcome ++ ",true") :: rows
  IO.FS.writeFile "../data/corpus.csv" (String.intercalate "\n" rows.reverse ++ "\n")
  unless rows.length == 1267 do throw (IO.userError "unexpected test count")
  IO.println "422 finite programs, three inherited stacks each, 1266 checked trace executions"
  unless walk (dropFirstRelease (eval (.usingResource 7 .skip)).events) [] == some [7] do
    throw (IO.userError "single-scope leak mutation escaped")
  unless walk (dropFirstRelease (eval nestedFail).events) [] == none do
    throw (IO.userError "nested mismatch mutation escaped")
  unless walk [.acquire 7,.acquire 3,.release 7,.release 3] [] == none do
    throw (IO.userError "wrong release order escaped")
  IO.println "three controlled cleanup faults detected"
  IO.println s!"nested: {repr (eval nestedFail)}"
  IO.println s!"recovery: {repr (eval recovery)}"
  IO.println s!"handler fails: {repr (eval handlerFails)}"
