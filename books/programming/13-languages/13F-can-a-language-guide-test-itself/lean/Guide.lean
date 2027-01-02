namespace Guide

def report (mode : Nat) (a b : Int) : Option Int :=
  if b = 0 then (if mode = 2 then some 0 else none)
  else
    let q : Int := Int.ofNat (a.natAbs / b.natAbs)
    let opposite := decide (a < 0) != decide (b < 0)
    if opposite then
      some (-(q + if mode == 1 && a.natAbs % b.natAbs != 0 then 1 else 0))
    else some q

def cases : List (Int × Int) := [(7,3),(-7,3),(7,-3),(-7,-3),(-6,3),(0,3),(1,0),(-10000,7)]
def changed (mode : Nat) : Nat :=
  (cases.filter fun (a,b) => report 0 a b != report mode a b).length

theorem compatible_upgrade : changed 0 = 0 := by decide
theorem floor_upgrade : changed 1 = 3 := by decide
theorem zero_upgrade : changed 2 = 1 := by decide
theorem negative_witness : report 0 (-7) 3 = some (-2) ∧ report 1 (-7) 3 = some (-3) := by decide
theorem exact_control : report 0 (-6) 3 = report 1 (-6) 3 := by decide
theorem zero_witness : report 0 1 0 = none ∧ report 2 1 0 = some 0 := by decide

#print axioms compatible_upgrade
#print axioms floor_upgrade
#print axioms zero_upgrade
#print axioms negative_witness
#print axioms exact_control
#print axioms zero_witness

end Guide
