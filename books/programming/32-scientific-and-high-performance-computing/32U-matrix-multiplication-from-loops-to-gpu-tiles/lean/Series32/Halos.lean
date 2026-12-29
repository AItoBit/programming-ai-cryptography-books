import Series32.Heat

/-!
# Halo depth, heat and Jacobi

Rows have integer coordinates. Each rank owns an inclusive interval and keeps
all columns. Exterior cells are represented explicitly, with zero values for
homogeneous Dirichlet data. A local trace may contain arbitrary stale data
outside its shrinking interval. Agreement is conditional on correct input rows
and correct synchronous updates there. MPI transport is outside this model.

The dependence theorem applies to any deterministic scalar operation, even
one with rounding. The stability results below use exact integer numerators
on a common scale. They make no floating-point error claim.
-/

namespace Series32.Halos

abbrev Field (α : Type) := Int → Int → α
/-- Time, row, column, center, north, south, west, east. -/
abbrev Rule (α : Type) := Nat → Int → Int → α → α → α → α → α → α

variable {α : Type}

def update (f : Rule α) (t : Nat) (u : Field α) (i j : Int) : α :=
  f t i j (u i j) (u (i-1) j) (u (i+1) j) (u i (j-1)) (u i (j+1))

def run (f : Rule α) (u : Field α) : Nat → Field α
  | 0 => u
  | t+1 => update f t (run f u t)

/-- The first interval contains the owned rows and s rows on either side.
Each step consumes one row on each side. -/
def Band (lo hi : Int) (s t : Nat) (i : Int) : Prop :=
  lo - s + t ≤ i ∧ i ≤ hi + s - t

def Valid (lo hi : Int) (s : Nat) (f : Rule α) (v : Nat → Field α) : Prop :=
  ∀ t, t < s → ∀ i, Band lo hi s (t+1) i → ∀ j,
    v (t+1) i j = update f t (v t) i j

/-- Every cell still in the shrinking interval matches the reference. -/
theorem shrinking {lo hi : Int} {s : Nat} {f : Rule α} {u : Field α}
    {v : Nat → Field α}
    (initial : ∀ i, Band lo hi s 0 i → ∀ j, v 0 i j = u i j)
    (valid : Valid lo hi s f v) (t : Nat) (ht : t ≤ s) :
    ∀ i, Band lo hi s t i → ∀ j, v t i j = run f u t i j := by
  induction t with
  | zero => exact initial
  | succ t ih =>
    intro i h j
    rw [valid t (by omega) i h j, run]
    unfold Band at h
    have hprev := ih (by omega)
    have mid := hprev i (by unfold Band; omega)
    have north := hprev (i-1) (by unfold Band; omega)
    have south := hprev (i+1) (by unfold Band; omega)
    unfold update
    rw [mid, north, south, mid, mid]

/-- In particular, s initial halo rows suffice for s synchronous steps. -/
theorem owned {lo hi : Int} {s : Nat} {f : Rule α} {u : Field α}
    {v : Nat → Field α}
    (initial : ∀ i, Band lo hi s 0 i → ∀ j, v 0 i j = u i j)
    (valid : Valid lo hi s f v) (i j : Int) (h : lo ≤ i ∧ i ≤ hi) :
    v s i j = run f u s i j :=
  shrinking initial valid s (by omega) i (by unfold Band; omega) j

/-- Two full solutions need only agree on the initial slab and halo. -/
theorem same_halo (f : Rule α) (u v : Field α) (lo hi : Int) (s : Nat)
    (initial : ∀ i, Band lo hi s 0 i → ∀ j, v i j = u i j)
    (i j : Int) (h : lo ≤ i ∧ i ≤ hi) :
    run f v s i j = run f u s i j :=
  owned (v := run f v) (u := u) (s := s) initial (by unfold Valid; intros; rfl) i j h

/-! ## 32M

The mask is true at interior cells. Inputs use an arbitrary common denominator
D. At step t the output denominator is D times 8^t. -/

def heat (inside : Field Bool) : Rule Int :=
  fun _ i j c n s w e => if inside i j then Heat.step8 c n s w e else 0

theorem heat_halo (inside : Field Bool) (u : Field Int) (v : Nat → Field Int)
    (lo hi : Int) (s : Nat)
    (initial : ∀ i, Band lo hi s 0 i → ∀ j, v 0 i j = u i j)
    (valid : Valid lo hi s (heat inside) v) (i j : Int) (h : lo ≤ i ∧ i ≤ hi) :
    v s i j = run (heat inside) u s i j :=
  owned initial valid i j h

/-- Zero must lie between the initial bounds to accommodate exterior zeros. -/
theorem heat_maximum (inside : Field Bool) (u : Field Int) (a b : Int)
    (hz : a ≤ 0 ∧ 0 ≤ b) (hu : ∀ i j, a ≤ u i j ∧ u i j ≤ b) (t : Nat) :
    ∀ i j, 8^t * a ≤ run (heat inside) u t i j ∧
      run (heat inside) u t i j ≤ 8^t * b := by
  induction t with
  | zero => simpa [run] using hu
  | succ t ih =>
    intro i j
    rw [run, update, heat]
    split
    · have h := Heat.maximum_principle _ _ _ _ _ _ _ (ih i j) (ih (i-1) j)
        (ih (i+1) j) (ih i (j-1)) (ih i (j+1))
      rw [Int.pow_succ, Int.mul_comm (8^t : Int) 8, Int.mul_assoc, Int.mul_assoc]
      exact h
    · have hp : 0 ≤ (8:Int)^(t+1) := Int.pow_nonneg (by decide)
      exact ⟨Int.mul_nonpos_of_nonneg_of_nonpos hp hz.1, Int.mul_nonneg hp hz.2⟩

/-! ## 32F

The right-hand side and the initial guess use the same scale D. The Jacobi
denominator is D times 5^t after t steps. Multiplying the source by 5^t
inside the recurrence keeps it at its original physical value. -/

def jacobi (inside : Field Bool) (rhs : Field Int) : Rule Int :=
  fun t i j _ n s w e =>
    if inside i j then 5^t * rhs i j + (n+s) + (w+e) else 0

theorem jacobi_halo (inside : Field Bool) (rhs u : Field Int) (v : Nat → Field Int)
    (lo hi : Int) (s : Nat)
    (initial : ∀ i, Band lo hi s 0 i → ∀ j, v 0 i j = u i j)
    (valid : Valid lo hi s (jacobi inside rhs) v) (i j : Int) (h : lo ≤ i ∧ i ≤ hi) :
    v s i j = run (jacobi inside rhs) u s i j :=
  owned initial valid i j h

/-- A common source cancels. After division by D times 5^t this gives the
supremum bound (4/5)^t times the initial error bound d/D. -/
theorem jacobi_contraction (inside : Field Bool) (rhs u v : Field Int)
    (d : Int) (hd : 0 ≤ d) (h : ∀ i j, -d ≤ u i j - v i j ∧ u i j - v i j ≤ d)
    (t : Nat) :
    ∀ i j, let diff := run (jacobi inside rhs) u t i j - run (jacobi inside rhs) v t i j
           (-(4^t * d) ≤ diff ∧ diff ≤ 4^t * d) := by
  induction t with
  | zero => simpa [run] using h
  | succ t ih =>
    intro i j
    have hn := ih (i-1) j
    have hs := ih (i+1) j
    have hw := ih i (j-1)
    have he := ih i (j+1)
    have hp : 0 ≤ (4:Int)^t * d := Int.mul_nonneg (Int.pow_nonneg (by decide)) hd
    simp only [run, update, jacobi, Int.pow_succ (4:Int), Int.mul_comm (4^t:Int) 4, Int.mul_assoc]
    split <;> omega

end Series32.Halos
