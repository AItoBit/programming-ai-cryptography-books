namespace Serial
def idBytes (n : Nat) : List Nat := [n / 256, n % 256]
def labelBytes (s : List Nat) : List Nat := s.length :: s
def encode (labelFirst : Bool) (n : Nat) (s : List Nat) : List Nat :=
  if labelFirst then labelBytes s ++ idBytes n else idBytes n ++ labelBytes s

theorem recombine (n : Nat) : 256*(n/256) + n%256 = n := by
  have h := Nat.mod_add_div n 256
  omega

theorem sameWidth (n : Nat) (s : List Nat) :
    (encode true n s).length = (encode false n s).length := by
  simp [encode,labelBytes,idBytes] <;> omega

theorem exerciseBigEndian : idBytes 256 = [1,0] := rfl
theorem exerciseLabel : labelBytes [65,66] = [2,65,66] := rfl
theorem exerciseOrdering :
    encode false 256 [65] = [1,0,1,65] ∧
    encode true 256 [65] = [1,65,1,0] := by decide

#print axioms recombine
#print axioms sameWidth
#print axioms exerciseBigEndian
#print axioms exerciseLabel
#print axioms exerciseOrdering
end Serial
