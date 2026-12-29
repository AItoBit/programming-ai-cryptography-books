import Lean

namespace TensorCompiler

abbrev Row := List Int
abbrev Matrix := List Row

def dot (xs ys : Row) : Int := (List.zipWith (· * ·) xs ys).foldl (· + ·) 0

/-- A fuelled partition. For positive width, each nonempty recursive step
consumes one or more entries. At zero fuel the partition keeps the remainder. -/
def chunks (width : Nat) : Nat → List α → List (List α)
  | 0, xs => [xs]
  | fuel + 1, xs =>
    if xs.isEmpty then [] else xs.take width :: chunks width fuel (xs.drop width)

theorem flatten_chunks (width fuel : Nat) (xs : List α) :
    (chunks width fuel xs).flatten = xs := by
  induction fuel generalizing xs with
  | zero => simp [chunks]
  | succ fuel ih =>
    cases xs with
    | nil => simp [chunks]
    | cons x xs =>
      simp only [chunks, List.isEmpty_cons, Bool.false_eq_true, if_false, List.flatten_cons]
      rw [ih, List.take_append_drop]

theorem visits_indices_in_order (width n : Nat) :
    (chunks width n (List.range n)).flatten = List.range n :=
  flatten_chunks width n (List.range n)

theorem every_chunk_bounded (width fuel : Nat) (xs : List α)
    (hw : 0 < width) (hf : xs.length ≤ fuel) :
    ∀ group ∈ chunks width fuel xs, group.length ≤ width := by
  induction fuel generalizing xs with
  | zero =>
    cases xs with
    | nil => simp [chunks]
    | cons x xs => simp at hf
  | succ fuel ih =>
    cases xs with
    | nil => simp [chunks]
    | cons x xs =>
      simp only [chunks, List.isEmpty_cons, Bool.false_eq_true, if_false, List.mem_cons]
      intro group hm
      rcases hm with rfl | hm
      · rw [List.length_take]
        exact Nat.min_le_left _ _
      · refine ih _ ?_ group hm
        rw [List.length_drop, List.length_cons]
        simp only [List.length_cons] at hf
        omega

def productTiled (width : Nat) (xs ys : Row) : Int :=
  let products := List.zipWith (· * ·) xs ys
  (chunks width products.length products).foldl
    (fun carry block => block.foldl (· + ·) carry) 0

theorem fold_chunks (groups : List Row) (carry : Int) :
    groups.foldl (fun acc block => block.foldl (· + ·) acc) carry =
      groups.flatten.foldl (· + ·) carry := by
  induction groups generalizing carry with
  | nil => rfl
  | cons block tail ih =>
    simp only [List.foldl_cons, List.flatten_cons, List.foldl_append]
    exact ih (block.foldl (· + ·) carry)

theorem tiled_cell_preserves_dot (width : Nat) (xs ys : Row) :
    productTiled width xs ys = dot xs ys := by
  unfold productTiled dot
  rw [fold_chunks, flatten_chunks]

def baseline (a columns : Matrix) (bias : Row) : Matrix :=
  a.map fun row => List.zipWith (fun column d => dot row column + d) columns bias

def tiled (width : Nat) (a columns : Matrix) (bias : Row) : Matrix :=
  let tmp := a.map fun row => columns.map (productTiled width row)
  tmp.map fun row => List.zipWith (· + ·) row bias

def fused (width : Nat) (a columns : Matrix) (bias : Row) : Matrix :=
  a.map fun row => List.zipWith (fun col d => productTiled width row col + d) columns bias

theorem zip_map (f : α → β) (g : β → γ → δ) (xs : List α) (ys : List γ) :
    List.zipWith g (xs.map f) ys = List.zipWith (fun x y => g (f x) y) xs ys := by
  induction xs generalizing ys <;> cases ys <;> simp_all [List.zipWith]

theorem fusion_preserves_output (width : Nat) (a columns : Matrix) (bias : Row) :
    tiled width a columns bias = fused width a columns bias := by
  simp only [tiled, fused, List.map_map, Function.comp_def, zip_map]

theorem fused_preserves_baseline (width : Nat) (a columns : Matrix) (bias : Row) :
    fused width a columns bias = baseline a columns bias := by
  simp only [fused, baseline, tiled_cell_preserves_dot]

def shapeOK (m ka kb n biasCount : Nat) : Bool :=
  decide (0 < m ∧ m ≤ 128 ∧ 0 < ka ∧ ka ≤ 128 ∧ 0 < kb ∧ kb ≤ 128 ∧
          0 < n ∧ n ≤ 128 ∧ 0 < biasCount ∧ biasCount ≤ 128 ∧
          ka = kb ∧ biasCount = n)

theorem incompatible_rejected (m ka kb n biasCount : Nat) (h : ka ≠ kb) :
    shapeOK m ka kb n biasCount = false := by
  unfold shapeOK
  exact decide_eq_false (by intro ok; exact h ok.2.2.2.2.2.2.2.2.2.2.1)

theorem valid_row_major_offset (i j m n : Nat) (hi : i < m) (hj : j < n) :
    i * n + j < m * n := by
  have step : (i + 1) * n ≤ m * n := Nat.mul_le_mul_right n (by omega)
  rw [Nat.add_mul, Nat.one_mul] at step
  omega

theorem clamp_contains_tile (start width limit pos : Nat)
    (h : pos < min (start + width) limit) : pos < limit :=
  Nat.lt_of_lt_of_le h (Nat.min_le_right _ _)

theorem changed_contribution (carry a x b : Int) (ha : a = -1) (hx : x = 0) :
    (carry + x * b) - (carry + a * b) = b := by
  simp [ha, hx]
  omega

theorem bias_added_once (p d₀ d₁ : Int) : (p + d₁) - (p + d₀) = d₁ - d₀ := by omega

theorem bounded_product {x y : Int} (hx : x.natAbs ≤ 1000000) (hy : y.natAbs ≤ 1000000) :
    (x * y).natAbs ≤ 1000000000000 := by
  rw [Int.natAbs_mul]
  exact Nat.mul_le_mul hx hy

theorem prefix_bound (terms : Row) (start : Int)
    (h : ∀ x ∈ terms, x.natAbs ≤ 1000000000000) :
    (terms.foldl (· + ·) start).natAbs ≤ start.natAbs + terms.length * 1000000000000 := by
  induction terms generalizing start with
  | nil => simp
  | cons x terms ih =>
    simp only [List.foldl_cons, List.length_cons]
    have head := h x (by simp)
    have tail : ∀ y ∈ terms, y.natAbs ≤ 1000000000000 := by
      intro y hy
      exact h y (by simp [hy])
    have step := ih (start + x) tail
    have tri := Int.natAbs_add_le start x
    omega

theorem cell_bound (terms : Row) (bias : Int) (hlen : terms.length ≤ 128)
    (h : ∀ x ∈ terms, x.natAbs ≤ 1000000000000) (hb : bias.natAbs ≤ 1000000) :
    (terms.foldl (· + ·) 0 + bias).natAbs ≤ 128000001000000 := by
  have total := prefix_bound terms 0 h
  have tri := Int.natAbs_add_le (terms.foldl (· + ·) 0) bias
  simp only [Int.natAbs_zero, Nat.zero_add] at total
  omega

def aOriginal : Matrix := [[1, 2, -1], [0, 3, 4]]
def aChanged : Matrix := [[1, 2, 0], [0, 3, 4]]
def bColumns : Matrix := [[2, 1, 3], [1, -2, 0], [-1, 2, 1], [0, 3, -2]]
def exampleBias : Row := [1, -1, 2, 4]

theorem exercise1_original : baseline aOriginal bColumns exampleBias =
    [[2, -4, 4, 12], [16, -7, 12, 5]] := by decide

theorem exercise1_changed : baseline aChanged bColumns exampleBias =
    [[5, -4, 5, 10], [16, -7, 12, 5]] := by decide

theorem exercise2_shape : shapeOK 2 3 2 4 4 = false := by decide

theorem exercise3_tail : chunks 2 5 (List.range 5) = [[0, 1], [2, 3], [4]] := by decide

theorem exercise4_example : fused 2 [[1, 2, 3]] [[-1, 0, 1], [2, -2, 0]] [7, -5] =
    [[9, -7]] := by decide

end TensorCompiler
