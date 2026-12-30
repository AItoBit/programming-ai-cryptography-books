import Certificates

open Tile Cases

def tally (items : List (Cert × Cert)) : Nat × Nat :=
  items.foldl (fun (p,m) (x,y) =>
    (p + (if check x then 1 else 0), m + (if check y then 1 else 0))) (0,0)

def main : IO Unit := do
  let (p,m) := tally heldOut
  IO.println s!"plain={p}/{heldOut.length} masked={m}/{heldOut.length}"
  IO.println "batch,rounds,checks,accepted,elapsed_ns"
  for i in [0:8] do
    let mut total := 0
    let start ← IO.monoNanosNow
    for _ in [0:1000] do
      for (a,b) in heldOut do
        if check a then total := total + 1
        if check b then total := total + 1
    let stop ← IO.monoNanosNow
    if total != 1000 * (p + m) then throw (IO.userError "inconsistent count")
    if i != 0 then IO.println s!"{i},1000,{heldOut.length * 2000},{total},{stop-start}"
