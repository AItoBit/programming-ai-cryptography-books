import Series32.Heat
namespace Series32.Accelerators
open Heat

theorem antisymmetry (c n s w e : Int) :
    step8 c n s w e + step8 (-c) (-n) (-s) (-w) (-e) = 0 := by
  unfold step8
  omega

/-- A non-boundary source contributes to the center and four neighbors. -/
def contribution (v : Int) := 4*v+v+v+v+v
theorem opposite (v : Int) : contribution v + contribution (-v) = 0 := by
  unfold contribution
  omega

theorem balanced (side : Int) :
    side + contribution 2048 + (-side) = 16384 := by
  unfold contribution
  omega

def groups (n : Nat) := (n+255)/256
theorem lengths : groups (513*517) = 1037 ∧ groups 1037 = 5 ∧ groups 5 = 1 := by decide

theorem fails_signal : (16384-12288 : Nat)*4 = 16384 ∧
    (16384-12288 : Nat)*100 > 16384 := by decide
end Series32.Accelerators
