import Semantics
open CounterLang

def samples (atoms : List Cmd) : List Cmd :=
  let pairs := atoms.flatMap (fun a => atoms.flatMap (fun b => [.seq a b,.ifZero a b]))
  atoms ++ pairs ++ pairs.flatMap (fun a =>
    atoms.flatMap (fun b => [.seq a b,.seq b a,.ifZero a b,.ifZero b a]))

def verify (ok : Bool) (label : String) : IO Unit :=
  unless ok do throw (IO.userError label)

def main : IO Unit := do
  let states := List.range 10
  let programs := samples [.skip,.set 0,.set 3,.bump 0,.bump 2]
  for program in programs do
    for state in states do
      verify (finish (weight program) (program,state) == some (run program state))
        s!"state {state}: {repr program}"
  IO.println s!"{programs.length * states.length} executions: bounded small-step and big-step agree."
  verify (next .skip 19 == none && finish 0 (.skip,19) == some 19) "skip must be terminal"
  verify (next guarded 0 == some (.set 6,0)) "zero guard"
  verify (next guarded 5 == some (.bump 2,5)) "nonzero guard"
  verify (run (.seq (.set 0) guarded) 5 == 6) "guard must see updated state"
  verify (finish 2 (orderExample,99) == none && finish 3 (orderExample,99) == some 5) "fuel"
  IO.println "Terminal, guard and cutoff checks passed."
  IO.println (repr (trace 3 (orderExample,99)))
  verify (weight (chain 10) == 20 && finish 20 (chain 10,4) == some 14) "chain"
  IO.println "Ten increments: initial 4, budget 20, final 14."

