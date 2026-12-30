import Init

namespace Tile

-- A proposed grid is data, never a proof. All fields are counts of elements.
structure Cert where
  rows : Nat
  cols : Nat
  gy : Nat
  gx : Nat
  src : Nat
  dst : Nat
  mask : Bool
  deriving Repr

def axis (size grid tile : Nat) (mask : Bool) : Bool :=
  decide (0 < size ∧ 0 < tile ∧ 0 < grid ∧ grid ≤ 65535 ∧
    (grid - 1) * tile < size ∧ size ≤ grid * tile ∧
    (mask = true ∨ grid * tile = size))

def check (c : Cert) : Bool :=
  axis c.rows c.gy 8 c.mask && axis c.cols c.gx 16 c.mask &&
    decide (c.rows * c.cols ≤ c.src ∧ c.rows * c.cols ≤ c.dst)

def visits (c : Cert) (r s : Nat) : Prop :=
  r < c.gy * 8 ∧ s < c.gx * 16 ∧
  (c.mask = true → r < c.rows ∧ s < c.cols)

theorem offset_lt {r s h w : Nat} (hr : r < h) (hs : s < w) :
    r * w + s < h * w := by
  calc
    r * w + s < r * w + w := Nat.add_lt_add_left hs _
    _ = (r + 1) * w := (Nat.succ_mul r w).symm
    _ ≤ h * w := Nat.mul_le_mul_right w hr

theorem axis_safe {n g t i : Nat} {m : Bool} (a : axis n g t m = true)
    (hi : i < g * t) (guarded : m = true → i < n) : i < n := by
  simp only [axis, decide_eq_true_eq] at a
  rcases a.2.2.2.2.2.2 with hm | hfull
  · exact guarded hm
  · exact hfull ▸ hi

theorem access_safe {c : Cert} (hc : check c = true)
    {r s : Nat} (v : visits c r s) :
    r * c.cols + s < c.src ∧ r * c.cols + s < c.dst := by
  simp only [check, Bool.and_eq_true, decide_eq_true_eq] at hc
  have hr := axis_safe hc.1.1 v.1 (fun h => (v.2.2 h).1)
  have hs := axis_safe hc.1.2 v.2.1 (fun h => (v.2.2 h).2)
  have bound := offset_lt hr hs
  exact ⟨Nat.lt_of_lt_of_le bound hc.2.1, Nat.lt_of_lt_of_le bound hc.2.2⟩

theorem lane_lt {b lane g t : Nat} (hb : b < g) (hl : lane < t) :
    b * t + lane < g * t := offset_lt hb hl

theorem locate {n g t i : Nat} {m : Bool} (a : axis n g t m = true)
    (hi : i < n) :
    i / t < g ∧ i % t < t ∧ i / t * t + i % t = i := by
  simp only [axis, decide_eq_true_eq] at a
  have ht := a.2.1
  refine ⟨(Nat.div_lt_iff_lt_mul ht).2 (Nat.lt_of_lt_of_le hi a.2.2.2.2.2.1),
    Nat.mod_lt _ ht, ?_⟩
  rw [Nat.mul_comm, Nat.add_comm]
  exact Nat.mod_add_div i t

theorem owner {b l t i : Nat} (hl : l < t) (he : b * t + l = i) :
    i / t = b ∧ i % t = l := by
  subst i
  rw [Nat.add_comm, Nat.mul_comm b t]
  simp [Nat.add_mul_div_left, Nat.add_mul_mod_self_left, Nat.div_eq_of_lt hl,
    Nat.mod_eq_of_lt hl, Nat.zero_lt_of_lt hl]

theorem coverage {c : Cert} (hc : check c = true) {r s : Nat}
    (hr : r < c.rows) (hs : s < c.cols) :
    ∃ byId bx y x, byId < c.gy ∧ bx < c.gx ∧ y < 8 ∧ x < 16 ∧
      byId * 8 + y = r ∧ bx * 16 + x = s := by
  simp only [check, Bool.and_eq_true] at hc
  obtain ⟨a,b,d⟩ := locate hc.1.1 hr
  obtain ⟨e,f,h⟩ := locate hc.1.2 hs
  exact ⟨_, _, _, _, a, e, b, f, d, h⟩

-- The final address fits even after scaling the element offset to bytes.
theorem byte_bound {c : Cert} (hc : check c = true)
    {r s : Nat} (v : visits c r s) :
    (r * c.cols + s) * 4 + 3 < 2 ^ 64 := by
  simp only [check, Bool.and_eq_true, decide_eq_true_eq] at hc
  have hr := axis_safe hc.1.1 v.1 (fun h => (v.2.2 h).1)
  have hs := axis_safe hc.1.2 v.2.1 (fun h => (v.2.2 h).2)
  have b := offset_lt hr hs
  simp only [axis, decide_eq_true_eq] at hc
  have rh : c.rows ≤ 65535 * 8 :=
    Nat.le_trans hc.1.1.2.2.2.2.2.1 (Nat.mul_le_mul_right 8 hc.1.1.2.2.2.1)
  have cw : c.cols ≤ 65535 * 16 :=
    Nat.le_trans hc.1.2.2.2.2.2.2.1 (Nat.mul_le_mul_right 16 hc.1.2.2.2.2.1)
  have total := Nat.mul_le_mul rh cw
  omega

theorem exercise1_edge : 16 * 21 + 20 = 356 ∧ 16 * 21 + 21 = 17 * 21 := by decide
theorem exercise2_no_mask : check ⟨17,21,3,2,357,357,false⟩ = false := by decide
theorem exercise3_short : check ⟨17,21,3,2,357,356,true⟩ = false := by decide
theorem exercise4_extra : check ⟨8,16,2,1,128,128,true⟩ = false := by decide

end Tile
