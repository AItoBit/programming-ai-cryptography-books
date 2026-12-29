import Std

/-! 32U exercises 1.1–3.3. Mathematical Integers model the bounded test values.
The proofs concern the index arithmetic and the padded dot product. -/
namespace Series32.Matrix

def firstSum (f : Nat → Int) : Nat → Int
  | 0 => 0
  | n+1 => firstSum f n + f n

def pad (f : Nat → Int) (k i : Nat) : Int := if i < k then f i else 0

theorem firstSum_agrees (f : Nat → Int) (k n : Nat) (h : n ≤ k) :
    firstSum (pad f k) n = firstSum f n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp only [firstSum, ih (by omega), pad, if_pos (show n < k by omega)]

theorem zero_extension (f : Nat → Int) (k extra : Nat) :
    firstSum (pad f k) (k + extra) = firstSum f k := by
  induction extra with
  | zero => exact firstSum_agrees f k k (by omega)
  | succ n ih =>
    rw [Nat.add_succ, firstSum, ih, pad, if_neg (by omega), Int.add_zero]

/-- Split a dot product into adjacent intervals, with no reordering. -/
theorem split (f : Nat → Int) (a b : Nat) :
    firstSum f (a+b) = firstSum f a + firstSum (fun i => f (a+i)) b := by
  induction b with
  | zero => simp [firstSum]
  | succ b ih => rw [Nat.add_succ, firstSum, ih, firstSum, Int.add_assoc]

def tiled (f : Nat → Int) (width : Nat) : Nat → Int
  | 0 => 0
  | b+1 => tiled f width b + firstSum (fun t => f (b*width+t)) width

theorem tile_partition (f : Nat → Int) (w b : Nat) :
    tiled f w b = firstSum f (b*w) := by
  induction b with
  | zero => simp [tiled, firstSum]
  | succ b ih => rw [tiled, ih, Nat.succ_mul, split]

theorem tiled_dot (f : Nat → Int) (k w b : Nat) (cover : k ≤ b*w) :
    tiled (pad f k) w b = firstSum f k := by
  rw [tile_partition]
  have he := zero_extension f k (b*w-k)
  rw [Nat.add_sub_of_le cover] at he
  exact he

def blocks (n w : Nat) := n / w + if n % w = 0 then 0 else 1

theorem covers (n w : Nat) (hw : 0 < w) : n ≤ blocks n w * w := by
  have hd := Nat.div_add_mod n w
  have hr := Nat.mod_lt n hw
  unfold blocks
  rw [Nat.mul_comm]
  split <;> simp only [Nat.mul_add, Nat.mul_zero, Nat.mul_one] <;> omega

/-- Exercise 1.3. For each fixed cell f(p) = A(i,p) B(p,j). -/
theorem all_widths (f : Nat → Int) (k w : Nat) (hw : 0 < w) :
    tiled (pad f k) w (blocks k w) = firstSum f k :=
  tiled_dot f k w _ (covers k w hw)

def dot (a b : List Int) := firstSum (fun p => a[p]?.getD 0 * b[p]?.getD 0) a.length

-- 1.1 and 1.2. All six oversized-tile cells are checked.
theorem omitted_term : dot [1,2,3] [7,9,11] - dot [1,2] [7,9] = 33 := by decide

def smallProduct (w : Nat) : List (List Int) :=
  ([[1,-2],[0,3]] : List (List Int)).map fun a =>
    ([[4,2],[1,-1],[0,5]] : List (List Int)).map fun b =>
      tiled (pad (fun p => a[p]?.getD 0 * b[p]?.getD 0) 2) w (blocks 2 w)

theorem oversized : smallProduct 8 = [[0,3,-10],[6,-3,15]] := by decide

-- 2.1. The coordinate inversion below uses the actual stride 4.
def offset (i j n : Nat) := i*n+j
theorem stride_example : offset 1 2 4 = 6 ∧
    ([7,8,9,10,11,12,13,14] : List Nat)[offset 1 2 4]? = some 13 := by decide

theorem stride_unique (i j r s : Nat) (hj : j < 4) (hs : s < 4)
    (h : offset i j 4 = offset r s 4) : i = r ∧ j = s := by
  unfold offset at h
  omega

-- 2.2. All columns of the row receive their p-th update simultaneously.
def rowUpdates (f : Nat → Nat → Int) : Nat → Nat → Int
  | 0, _ => 0
  | p+1, j => rowUpdates f p j + f p j

theorem interchange (f : Nat → Nat → Int) (k j : Nat) :
    rowUpdates f k j = firstSum (fun p => f p j) k := by
  induction k with
  | zero => rfl
  | succ k ih => rw [rowUpdates, ih, firstSum]

-- 2.3. Clip the increment before forming the endpoint.
def endpoint (i n w : Nat) : Option Nat :=
  if w = 0 then none else some (i + min w (n-i))

theorem endpoint_safe (i n w : Nat) (hi : i < n) (hw : 0 < w) :
    ∃ j, endpoint i n w = some j ∧ i < j ∧ j ≤ n := by
  refine ⟨i+min w (n-i), ?_, ?_, ?_⟩
  · simp [endpoint, Nat.ne_of_gt hw]
  · omega
  · omega

theorem extremes : endpoint 0 3 (2^64-1) = some 3 ∧ endpoint 0 3 0 = none := by decide

-- 3.1–3.2. Coordinate ownership, the last five stores and edge padding.
theorem ownership (i : Nat) : (i / 16)*16+i%16 = i := by omega
theorem grid : blocks 17 16 = 2 ∧ blocks 21 16 = 2 := by decide
theorem last_block (x y : Nat) :
    (16+y < 17 ∧ 16+x < 21) ↔ (y = 0 ∧ x < 5) := by omega
theorem padding : pad (fun p => ([7,9,11] : List Int)[p]?.getD 0) 3 2 = 11 ∧
    pad (fun _ => 99) 3 3 = 0 := by decide

-- 3.3. Exact input generators and a CPU check of the padded model.
def checkShape (m k n w : Nat) : Bool :=
  (List.range m).all fun i => (List.range n).all fun j =>
    let f := fun p => (Int.ofNat ((i*k+p)%11)-5) * (3-Int.ofNat ((p*n+j)%7))
    tiled (pad f k) w (blocks k w) == firstSum f k

def five : Bool := checkShape 2 3 2 2 && checkShape 1 1 1 16 &&
  checkShape 16 16 16 16 && checkShape 17 19 21 16 && checkShape 35 7 2 16

def cube (bound : Nat) (widths : List Nat) : Nat := Id.run do
  let mut count := 0
  for m in [1:bound+1] do
    for k in [1:bound+1] do
      for n in [1:bound+1] do
        for w in widths do
          if checkShape m k n w then count := count+1
  return count

end Series32.Matrix



