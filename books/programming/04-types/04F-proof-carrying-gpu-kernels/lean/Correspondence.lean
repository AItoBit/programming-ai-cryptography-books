import Bounds

namespace Tile

-- Model the early return in the masked implementation.
def returnsEarly (c : Cert) (r s : Nat) : Bool :=
  decide (c.rows ≤ r) || decide (c.cols ≤ s)

theorem falls_through (c : Cert) (r s : Nat) :
    returnsEarly c r s = false ↔ r < c.rows ∧ s < c.cols := by
  simp [returnsEarly, Nat.not_le]

theorem guarded_store {c : Cert} (hc : check c = true)
    {byId bx y x : Nat} (hy : byId < c.gy) (hx : bx < c.gx)
    (ty : y < 8) (tx : x < 16)
    (guard : c.mask = true → returnsEarly c (byId * 8 + y) (bx * 16 + x) = false) :
    let i := (byId * 8 + y) * c.cols + (bx * 16 + x)
    i < c.src ∧ i < c.dst :=
  access_safe hc ⟨lane_lt hy ty, lane_lt hx tx,
    fun m => (falls_through _ _ _).mp (guard m)⟩

theorem exercise1_tail :
    check ⟨17,21,3,2,357,357,true⟩ = true ∧
    (17 - 2*8) * (21 - 1*16) = 5 ∧ 16*21+16 = 352 := by decide

theorem exercise2_any (src dst : Nat) :
    check ⟨17,21,3,2,src,dst,false⟩ = false := by
  rfl

theorem exercise3_last : 2*8+0 = 16 ∧ 1*16+4 = 20 ∧ 16*21+20 = 356 := by decide

theorem exercise4_idle (y x : Nat) :
    returnsEarly ⟨8,16,2,1,128,128,true⟩ (8+y) x = true := by
  simp [returnsEarly]

theorem exercise5_wrong_guard :
    let r := 0
    let s := 21
    ¬ (17 ≤ r ∧ 21 ≤ s) ∧ (17 ≤ r ∨ 21 ≤ s) ∧ r*21+s < 357 := by decide

theorem exercise6_charge :
    33 * 33 * 128 = 139392 ∧ 257 * 513 = 131841 ∧
    139392 - 131841 = 7551 ∧ 131841 * 100 > 92 * 142121 := by decide

end Tile
