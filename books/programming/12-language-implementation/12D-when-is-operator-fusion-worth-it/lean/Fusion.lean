namespace Fusion

def stage (j x : Nat) : Nat := Nat.xor ((x + 3 + j) % (2 ^ 32)) (9 + 2 * j)

def separate (ops : List Nat) (xs : List Nat) : List Nat :=
  ops.foldl (fun values j => values.map (stage j)) xs

def fused (ops : List Nat) (xs : List Nat) : List Nat :=
  xs.map (fun x => ops.foldl (fun v j => stage j v) x)

theorem pointwise_fusion (ops xs : List Nat) : separate ops xs = fused ops xs := by
  induction ops generalizing xs with
  | nil => simp [separate, fused]
  | cons j js ih =>
    change separate js (xs.map (stage j)) = fused (j :: js) xs
    rw [ih]
    simp [fused, List.map_map, Function.comp_def]

def separateBytes (n k : Nat) : Nat := 8 * n * k
def fusedBytes (n : Nat) : Nat := 8 * n

theorem extra_traffic (n borders : Nat) :
    separateBytes n (borders + 1) = fusedBytes n + 8 * n * borders := by
  simp [separateBytes, fusedBytes, Nat.mul_add, Nat.add_comm]

theorem two_stage_example : fused [0, 1] [1] = [26] := by decide

theorem one_stage_traffic (n : Nat) : separateBytes n 1 = fusedBytes n := by
  simp [separateBytes, fusedBytes]

theorem bad_extra_can_lose : 400 + 8 + 300 > 2 * 400 + 16 - 150 := by decide

#print axioms pointwise_fusion
#print axioms extra_traffic
#print axioms two_stage_example
#print axioms one_stage_traffic
#print axioms bad_extra_can_lose

end Fusion
