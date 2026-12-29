import Lean

namespace TensorRewrites

def tiles (width : Nat) : Nat → List α → List (List α)
  | _, [] => []
  | 0, x :: xs => [x :: xs]
  | fuel + 1, x :: xs =>
    (x :: xs).take width :: tiles width fuel ((x :: xs).drop width)

theorem flatten_tiles (width fuel : Nat) (xs : List α) :
    (tiles width fuel xs).flatten = xs := by
  induction fuel generalizing xs with
  | zero => cases xs <;> simp [tiles]
  | succ fuel ih =>
    cases xs with
    | nil => rfl
    | cons x xs =>
      simp only [tiles, List.flatten_cons]
      rw [ih, List.take_append_drop]

theorem valid_tile_lengths (width fuel : Nat) (xs : List α)
    (hw : 0 < width) (hf : xs.length ≤ fuel) :
    ∀ block ∈ tiles width fuel xs, 0 < block.length ∧ block.length ≤ width := by
  induction fuel generalizing xs with
  | zero =>
    cases xs with
    | nil => simp [tiles]
    | cons x xs => simp at hf
  | succ fuel ih =>
    cases xs with
    | nil => simp [tiles]
    | cons x xs =>
      simp only [tiles, List.mem_cons]
      intro block hm
      rcases hm with rfl | hm
      · rw [List.length_take, List.length_cons]
        omega
      · refine ih _ ?_ block hm
        rw [List.length_drop, List.length_cons]
        simp only [List.length_cons] at hf
        omega

theorem nonfinal_tiles_full (width fuel : Nat) (xs : List α) :
    ∀ block ∈ (tiles width fuel xs).dropLast, block.length = width := by
  induction fuel generalizing xs with
  | zero => cases xs <;> simp [tiles]
  | succ fuel ih =>
    cases xs with
    | nil => simp [tiles]
    | cons x xs =>
      simp only [tiles]
      cases eq : tiles width fuel ((x :: xs).drop width) with
      | nil => simp
      | cons y ys =>
        simp only [List.dropLast_cons₂, List.mem_cons]
        intro block hb
        rcases hb with rfl | hb
        · apply List.length_take_of_le
          have remaining : (x :: xs).drop width ≠ [] := by
            intro empty
            rw [empty] at eq
            cases fuel <;> simp [tiles] at eq
          exact Nat.le_of_lt (Nat.lt_of_not_ge (fun h => remaining (List.drop_eq_nil_iff.mpr h)))
        · have next := ih ((x :: xs).drop width) block
          rw [eq] at next
          exact next hb

theorem no_unvisited_index (width n : Nat) :
    (tiles width n (List.range n)).flatten = List.range n :=
  flatten_tiles width n (List.range n)

def addAll (xs : List Int) (start : Int) : Int := xs.foldl (· + ·) start

def carryTiles (blocks : List (List Int)) (start : Int) : Int :=
  blocks.foldl (fun carry block => addAll block carry) start

theorem carry_flatten (blocks : List (List Int)) (start : Int) :
    carryTiles blocks start = addAll blocks.flatten start := by
  induction blocks generalizing start with
  | nil => rfl
  | cons head tail ih =>
    simpa only [carryTiles, addAll, List.foldl_cons, List.flatten_cons,
      List.foldl_append] using ih (addAll head start)

def baseline (xs : List Int) (bias : Int) : Int := addAll xs 0 + bias

def exactTiled (width : Nat) (xs : List Int) (bias : Int) : Int :=
  carryTiles (tiles width xs.length xs) 0 + bias

theorem tiled_preserves_integer_sum (width : Nat) (xs : List Int) (start : Int) :
    carryTiles (tiles width xs.length xs) start = addAll xs start := by
  rw [carry_flatten, flatten_tiles]

theorem tiled_preserves_epilogue (width : Nat) (xs : List Int) (bias : Int) :
    exactTiled width xs bias = baseline xs bias := by
  simp [exactTiled, baseline, tiled_preserves_integer_sum]

theorem exercise1_tail : tiles 2 5 ([3, 8, -2, 9, 1] : List Int) =
    [[3, 8], [-2, 9], [1]] := by decide

theorem exercise1_total : exactTiled 2 [3, 8, -2, 9, 1] 5 = 24 := by decide

theorem exercise2_carry :
    carryTiles (tiles 2 3 [3, 8, -2]) 7 = addAll [3, 8, -2] 7 :=
  tiled_preserves_integer_sum 2 [3, 8, -2] 7

theorem addAll_shift (xs : List Int) (start shift : Int) :
    addAll xs (start + shift) = addAll xs start + shift := by
  induction xs generalizing start with
  | nil => rfl
  | cons x xs ih =>
    simp only [addAll, List.foldl_cons]
    have h : start + shift + x = start + x + shift := by omega
    rw [h]
    exact ih (start + x)

-- An expression for diagnosing a proposed rule. The executable never selects it.
theorem repeated_bias_formula (xs : List Int) (start bias : Int) :
    addAll (xs.map (· + bias)) start = addAll xs start + (xs.length : Int) * bias := by
  induction xs generalizing start with
  | nil => simp [addAll]
  | cons x xs ih =>
    simp only [List.map_cons, addAll, List.foldl_cons, List.length_cons]
    have assoc : start + (x + bias) = start + x + bias := by omega
    rw [assoc]
    have step := ih (start + x + bias)
    have shift := addAll_shift xs (start + x) bias
    simp only [addAll] at step shift
    rw [step, shift]
    simp only [Int.natCast_succ, Int.add_mul, Int.one_mul]
    omega

theorem repeated_bias_difference (xs : List Int) (bias : Int) :
    addAll (xs.map (· + bias)) 0 - baseline xs bias = ((xs.length : Int) - 1) * bias := by
  rw [repeated_bias_formula, baseline, Int.sub_mul, Int.one_mul]
  omega

theorem exercise3_counterexample :
    baseline [1 * 3, 2 * 4] 5 = 16 ∧ addAll ([1 * 3, 2 * 4].map (· + (5 : Int))) 0 = 21 :=
  by decide

inductive Domain where
  | integer
  | binary32
  deriving Repr, DecidableEq

inductive Rule where
  | tiledCarry
  | repeatBias
  | reassociate
  deriving Repr, DecidableEq

def check : Domain → Rule → Nat → Bool
  | .integer, .tiledCarry, width => 0 < width
  | _, _, _ => false

def applyChecked (domain : Domain) (rule : Rule) (width : Nat)
    (xs : List Int) (bias : Int) : Option Int :=
  if check domain rule width then some (exactTiled width xs bias) else none

theorem admitted_bounds {domain : Domain} {rule : Rule} {width : Nat}
    (h : check domain rule width = true) :
    domain = .integer ∧ rule = .tiledCarry ∧ 0 < width := by
  cases domain <;> cases rule <;> simp_all [check]

theorem admitted_preserves_baseline {domain : Domain} {rule : Rule} {width : Nat}
    (h : check domain rule width = true) (xs : List Int) (bias : Int) :
    applyChecked domain rule width xs bias = some (baseline xs bias) := by
  simp [applyChecked, h, tiled_preserves_epilogue]

theorem exercise3_reject (width : Nat) (xs : List Int) (bias : Int) :
    applyChecked .integer .repeatBias width xs bias = none := rfl

theorem repeat_bias_unsound :
    ¬ ∀ xs : List Int, ∀ bias : Int, addAll (xs.map (· + bias)) 0 = baseline xs bias := by
  intro h
  have contradictionWitness := h [3, 8] 5
  exact (by decide : addAll ([3, 8].map (· + (5 : Int))) 0 ≠ baseline [3, 8] 5)
    contradictionWitness

/-- Round an integer within magnitude 2^25 to the binary32 grid,
where coefficients through 2^24 are exact and the next binade has spacing two. -/
def roundMagnitude (n : Nat) : Option Nat :=
  if n > 33554432 then none
  else if n ≤ 16777216 ∨ n % 2 = 0 then some n
  else if n % 4 = 1 then some (n - 1) else some (n + 1)

def round32 (z : Int) : Option Int :=
  (roundMagnitude z.natAbs).map fun n => if z < 0 then -(n : Int) else (n : Int)

theorem exact_small_magnitude (n : Nat) (h : n ≤ 16777216) :
    roundMagnitude n = some n := by
  have hlimit : ¬ n > 33554432 := by omega
  simp [roundMagnitude, hlimit, h]

theorem ties_even_neighbour (n : Nat) (hlo : 16777216 < n) (hhi : n ≤ 33554432)
    (hodd : n % 2 = 1) :
    ∃ k, roundMagnitude n = some k ∧ (k = n - 1 ∨ k = n + 1) ∧ k % 4 = 0 := by
  have hlimit : ¬ n > 33554432 := by omega
  have hnot : ¬ (n ≤ 16777216 ∨ n % 2 = 0) := by omega
  simp only [roundMagnitude, if_neg hlimit, if_neg hnot]
  split
  · refine ⟨n - 1, rfl, Or.inl rfl, ?_⟩
    omega
  · refine ⟨n + 1, rfl, Or.inr rfl, ?_⟩
    omega

def associate (a b c : Int) : Option (Int × Int) := do
  let a ← round32 a
  let b ← round32 b
  let c ← round32 c
  let ab ← round32 (a + b)
  let bc ← round32 (b + c)
  let left ← round32 (ab + c)
  let right ← round32 (a + bc)
  pure (left, right)

theorem exercise4_left_intermediate : round32 (16777216 + 1) = some 16777216 := by decide

theorem exercise4_right_intermediate : round32 (1 - 16777216) = some (-16777215) := by decide

theorem exercise4_binary32 : associate 16777216 1 (-16777216) = some (0, 1) := by decide

theorem exercise4_reject (width : Nat) : check .binary32 .reassociate width = false := rfl

end TensorRewrites
