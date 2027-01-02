namespace Renderer

def supports (host abi : Nat) : Bool :=
  ((host == 1 || host == 2) && abi == 1) || (host == 2 && abi == 2)

def scene : List (Nat × Nat) := [(0,0),(1,0),(2,0),(0,1),(1,1),(2,1)]
def legacy (x y : Nat) : Nat := 10*x + 20*y + 3
def modern (x y strength : Nat) : Nat := legacy x y + strength
def pixels (f : Nat → Nat → Nat) := scene.map fun (x,y) => f x y

def allowed (host abi : Nat) (shade : Bool) (imports : Nat) : Bool :=
  supports host abi && shade && imports == 0

theorem legacy_admitted : allowed 1 1 true 0 = true ∧ allowed 2 1 true 0 = true := by decide
theorem capability_rejected (host abi imports : Nat) :
    allowed host abi false imports = false := by simp [allowed]
theorem imports_rejected (host abi : Nat) : allowed host abi true 1 = false := by simp [allowed]
theorem future_abi_rejected : allowed 1 2 true 0 = false := by decide
theorem zero_strength_compatible : pixels (fun x y => modern x y 0) = pixels legacy := by simp [pixels, modern]
theorem fixed_scene : pixels legacy = [3,13,23,23,33,43] := by decide
theorem fixed_scene_exposed : pixels (fun x y => modern x y 7) = [10,20,30,30,40,50] := by decide

#print axioms legacy_admitted
#print axioms capability_rejected
#print axioms imports_rejected
#print axioms future_abi_rejected
#print axioms zero_strength_compatible
#print axioms fixed_scene
#print axioms fixed_scene_exposed

end Renderer
