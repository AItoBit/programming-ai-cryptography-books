import TensorRewrites

open TensorRewrites

def parseDomain : String → Option Domain
  | "integer" => some .integer
  | "binary32" => some .binary32
  | _ => none

def parseRule : String → Option Rule
  | "tiled" => some .tiledCarry
  | "repeat-bias" => some .repeatBias
  | "reassociate" => some .reassociate
  | _ => none

def dispatch : List String → Option String
  | "tile" :: width :: bias :: terms => do
    let width ← width.toNat?
    let bias ← bias.toInt?
    let terms ← terms.mapM String.toInt?
    pure (match applyChecked .integer .tiledCarry width terms bias with
      | some total => toString total
      | none => "rejected")
  | ["check", domain, rule, width] => do
    let domain ← parseDomain domain
    let rule ← parseRule rule
    let width ← width.toNat?
    pure (if check domain rule width then "accepted" else "rejected")
  | ["fp", x, y, z] => do
    let x ← x.toInt?
    let y ← y.toInt?
    let z ← z.toInt?
    pure (match associate x y z with
      | some (left, right) => s!"{left} {right}"
      | none => "outside model")
  | _ => none

def main (args : List String) : IO UInt32 :=
  match dispatch args with
  | some output => IO.println output *> pure 0
  | none => do
    IO.eprintln "usage: rewritecheck tile WIDTH BIAS [TERMS...] | check DOMAIN RULE WIDTH | fp A B C"
    pure 2
