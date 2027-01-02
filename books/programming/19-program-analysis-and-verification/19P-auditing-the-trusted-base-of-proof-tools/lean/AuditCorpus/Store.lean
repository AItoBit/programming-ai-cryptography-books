namespace Store

def write (mem : Nat → Nat) (slot value : Nat) (query : Nat) : Nat :=
  if slot = query then value else mem query

theorem shadow (mem : Nat → Nat) (slot a b query : Nat) :
    write (write mem slot a) slot b query = write mem slot b query := by
  by_cases same : slot = query <;> simp [write, same]

theorem distinct (mem : Nat → Nat) (p q a b : Nat) (different : p ≠ q) :
    write (write mem p a) q b p = a := by
  have reverse : q ≠ p := fun h => different h.symm
  simp [write, reverse]

theorem example_case : write (write (fun _ => 0) 3 1) 4 2 3 = 1 := rfl

#print axioms shadow
#print axioms distinct
#print axioms example_case

end Store
