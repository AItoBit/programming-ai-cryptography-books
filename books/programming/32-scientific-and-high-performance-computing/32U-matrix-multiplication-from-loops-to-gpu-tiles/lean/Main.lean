import Series32
open Series32
def main : IO Unit := do
  let a := Matrix.cube 5 [1,2,3,8]
  let b := Matrix.cube 9 [4]
  unless a == 500 && b == 729 && Matrix.five do
    throw (IO.userError "matrix comparison failed")
  IO.println s!"32U: {a} shape-width pairs, {b} width-four cases and five device shapes passed"
  IO.println s!"32U: batch medians ns {Evidence.median7 Evidence.direct} / {Evidence.median7 Evidence.shared}"
  IO.println s!"32M: four-rank payload {Heat.bytes 4 1024 128} bytes"
  IO.println s!"32D: squared RHS norm in scaled coordinates at p=46 is {Mixed.sq (Mixed.mul (2^46) Mixed.target)}"
  IO.println s!"32P: isolated source contributes {Accelerators.contribution 2048} ticks"
  IO.println s!"32F: {Communication.sends 2 88 1} -> {Communication.sends 2 88 8} sends"
