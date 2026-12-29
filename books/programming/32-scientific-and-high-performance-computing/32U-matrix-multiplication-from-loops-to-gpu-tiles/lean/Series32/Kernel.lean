import Series32.Matrix
import Series32.Evidence

/-! Abstract integer semantics of 32U. The input arrays are flat with the
given strides. Shared loads are visible to the entire group at the point of
consumption. The device memory model is a separate implementation obligation. -/
namespace Series32.Kernel
open Matrix

def read (a : Nat → Int) (m n i j : Nat) :=
  if i < m ∧ j < n then a (i*n+j) else 0

theorem in_bounds {i j m n : Nat} (hi : i < m) (hj : j < n) :
    i*n+j < m*n := by
  have h := Nat.mul_le_mul_right n hi
  rw [Nat.succ_mul] at h
  omega

theorem owner {i n w : Nat} (hi : i < n) (hw : 0 < w) :
    i/w < blocks n w ∧ i%w < w ∧ w*(i/w)+i%w = i :=
  ⟨(Nat.div_lt_iff_lt_mul hw).mpr (Nat.lt_of_lt_of_le hi (covers n w hw)),
    Nat.mod_lt i hw, Nat.div_add_mod i w⟩

theorem unique_owner {w b t i : Nat} (ht : t < w) (he : w*b+t = i) :
    b = i/w ∧ t = i%w := by
  subst i
  rw [Nat.mul_add_div (by omega : w > 0), Nat.div_eq_of_lt ht, Nat.mul_add_mod,
      Nat.mod_eq_of_lt ht, Nat.add_zero]
  exact ⟨rfl,rfl⟩

theorem distinct_stores {i j r s n : Nat} (hj : j < n) (hs : s < n)
    (h : i*n+j = r*n+s) : i = r ∧ j = s := by
  rw [Nat.mul_comm i, Nat.mul_comm r] at h
  obtain ⟨hb,ht⟩ := unique_owner hj h
  obtain ⟨hr,hu⟩ := unique_owner (b := r) hs rfl
  exact ⟨hb.trans hr.symm,ht.trans hu.symm⟩

def direct (a b : Nat → Int) (k n i j : Nat) :=
  firstSum (fun p => a (i*k+p) * b (p*n+j)) k

def cooperative (a b : Nat → Int) (m k n i j w : Nat) :=
  tiled (fun p => read a m k i p * read b k n p j) w (blocks k w)

/-- All shapes and all legal outputs, including the last partial group. -/
theorem equal_cells (a b : Nat → Int) {m k n i j w : Nat}
    (hi : i < m) (hj : j < n) (hw : 0 < w) :
    cooperative a b m k n i j w = direct a b k n i j := by
  have eq : (fun p => read a m k i p * read b k n p j) =
      pad (fun p => a (i*k+p) * b (p*n+j)) k := by
    funext p
    by_cases hp : p < k <;> simp [read, pad, hi, hj, hp]
  unfold cooperative direct
  rw [eq, all_widths _ _ _ hw]

theorem accumulation (f : Nat → Int) (n : Nat)
    (h : ∀ p, p < n → (f p).natAbs ≤ 15) :
    (firstSum f n).natAbs ≤ 15*n := by
  induction n with
  | zero => simp [firstSum]
  | succ n ih =>
    rw [firstSum, Nat.mul_succ]
    exact Nat.le_trans (Int.natAbs_add_le ..)
      (Nat.add_le_add (ih (fun p hp => h p (by omega))) (h n (by omega)))

/-- Each prefix of the signed dot product in the device fixtures is safe. -/
theorem safe_sum (a b : Nat → Int) (n : Nat) (hn : n ≤ 257)
    (ha : ∀ p, (a p).natAbs ≤ 5) (hb : ∀ p, (b p).natAbs ≤ 3) :
    (firstSum (fun p => a p * b p) n).natAbs ≤ 3855 := by
  apply Nat.le_trans (accumulation _ _ ?_) (by omega)
  intro p _
  rw [Int.natAbs_mul]
  exact Nat.mul_le_mul (ha p) (hb p)

open Evidence
theorem first_bad (prior : List Stage) (s : Stage) (later : List (Stage × Bool)) :
    firstFailure (prior.map (fun k => (k,true)) ++ (s,false)::later) = some s := by
  induction prior <;> simp_all [firstFailure]

theorem no_failures (events : List (Stage × Bool)) :
    firstFailure events = none ↔ ∀ e ∈ events, e.2 = true := by
  induction events with
  | nil => simp [firstFailure]
  | cons e es ih =>
    obtain ⟨s,ok⟩ := e
    cases ok <;> simp [firstFailure,ih]

theorem release_iff (events : List (Stage × Bool)) :
    publish events = true ↔
    events.map Prod.fst = required ∧ ∀ e ∈ events, e.2 = true := by
  simp [publish, no_failures]

end Series32.Kernel
