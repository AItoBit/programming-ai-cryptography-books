import Series32.Matrix
import Series32.Accelerators

/-! 32P. All values are exact integers on a common scale. In particular, the
stencil numerator uses a denominator eight times the input denominator.
Each halving step reads the previous step's values. This models the intended
barrier semantics. The proof makes no claim about compiled kernels, scheduling
or binary32 rounding. The exact sum serves as a reference for the signal test. -/

namespace Series32.Reduction
open Matrix Accelerators Heat

theorem sum_add (x y : Nat → Int) (n : Nat) :
    firstSum (fun i => x i + y i) n = firstSum x n + firstSum y n := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [firstSum, ih]; omega

/-- With 2^(d+1) active lanes, the next stride is 2^d. Only the lower
half survives. For d+1 = 8, the strides run from 128 down to 1. -/
def tree : Nat → (Nat → Int) → Int
  | 0, x => x 0
  | d+1, x => tree d (fun t => x t + x (t + 2^d))

theorem tree_exact (d : Nat) (x : Nat → Int) :
    tree d x = firstSum x (2^d) := by
  induction d generalizing x with
  | zero => simp [tree, firstSum]
  | succ d ih =>
    rw [tree, ih, sum_add, Nat.pow_succ, Nat.mul_two, Matrix.split]
    simp only [Nat.add_comm]

/-- Block b loads consecutive cells, filling unused lanes with zero. -/
def partialSum (d n : Nat) (x : Nat → Int) (b : Nat) : Int :=
  tree d (fun t => pad x n (b * 2^d + t))

theorem padded_pass (d n blocks : Nat) (x : Nat → Int)
    (cover : n ≤ blocks * 2^d) :
    firstSum (partialSum d n x) blocks = firstSum x n := by
  refine Eq.trans ?_ (tiled_dot x n (2^d) blocks cover)
  clear cover
  induction blocks with
  | zero => rfl
  | succ b ih => rw [firstSum, tiled, ih, partialSum, tree_exact]

theorem pass256 (n : Nat) (x : Nat → Int) :
    firstSum (partialSum 8 n x) (groups n) = firstSum x n := by
  apply padded_pass
  unfold groups
  change n ≤ (n + 255) / 256 * 256
  omega

/-- The GPU host loop stops when one scalar remains. Extend to empty inputs
by assigning the empty sum zero. Actual experiment dimensions are positive. -/
def reduce (n : Nat) (x : Nat → Int) : Int :=
  if n ≤ 1 then pad x n 0
  else reduce (groups n) (partialSum 8 n x)
termination_by n
decreasing_by unfold groups; omega

theorem reduce_exact (n : Nat) (x : Nat → Int) : reduce n x = firstSum x n := by
  induction n using Nat.strongRecOn generalizing x with
  | ind n ih =>
    rw [reduce]
    split
    · have h : n = 0 ∨ n = 1 := by omega
      rcases h with rfl | rfl <;> simp [pad, firstSum]
    · rw [ih (groups n) (by unfold groups; omega), pass256]

/-- The experiment emits 1037 partials, then 5, then one scalar. -/
theorem grid_exact (x : Nat → Int) :
    partialSum 8 5 (partialSum 8 1037 (partialSum 8 (513*517) x)) 0 =
      firstSum x (513*517) := by
  have a := pass256 (513*517) x
  have b := pass256 1037 (partialSum 8 (513*517) x)
  have c := pass256 5 (partialSum 8 1037 (partialSum 8 (513*517) x))
  rw [lengths.1] at a
  rw [lengths.2.1] at b
  rw [lengths.2.2, firstSum, firstSum, Int.zero_add] at c
  exact c.trans (b.trans a)

/-! The zero exterior removes one contribution per exposed edge. On a
one-row or one-column grid the two opposite edges coincide and both count. -/

def axis (x : Nat → Int) (n i : Nat) : Int :=
  (if i = 0 then 0 else x (i-1)) + pad x n (i+1)

theorem axis_sum (x : Nat → Int) (n : Nat) :
    firstSum (axis x (n+1)) (n+1) =
      2 * firstSum x (n+1) - (x 0 + x n) := by
  have left : firstSum (fun i => if i = 0 then 0 else x (i-1)) (n+1) =
      firstSum x n := by
    induction n with
    | zero => simp [firstSum]
    | succ n ih =>
      rw [firstSum, ih, firstSum]
      simp
  have right := Matrix.split (pad x (n+1)) 1 (n+1)
  have head : firstSum (pad x (n+1)) 1 = x 0 := by simp [firstSum, pad]
  rw [Nat.add_comm 1, zero_extension, head] at right
  have shift : (fun i => pad x (n+1) (1+i)) = (fun i => pad x (n+1) (i+1)) := by
    funext i
    rw [Nat.add_comm 1]
  rw [shift, firstSum] at right
  unfold axis
  rw [sum_add, left]
  have last : firstSum x (n+1) = firstSum x n + x n := rfl
  omega

theorem sum_sub (x y : Nat → Int) (n : Nat) :
    firstSum (fun i => x i - y i) n = firstSum x n - firstSum y n := by
  induction n with
  | zero => rfl
  | succ n ih => simp only [firstSum, ih]; omega

theorem sum_scale (a : Int) (x : Nat → Int) (n : Nat) :
    firstSum (fun i => a * x i) n = a * firstSum x n := by
  induction n with
  | zero => simp [firstSum]
  | succ n ih => simp only [firstSum, ih, Int.mul_add]

def total (x : Nat → Nat → Int) (m n : Nat) : Int :=
  firstSum (fun r => firstSum (x r) n) m

theorem transpose (x : Nat → Nat → Int) (m n : Nat) :
    total (fun c r => x r c) n m = total x m n := by
  unfold total
  induction n with
  | zero =>
    have h : firstSum (fun _ => (0 : Int)) m = 0 := by
      induction m with
      | zero => rfl
      | succ m ih => simp only [firstSum, ih, Int.add_zero]
    simp only [firstSum, h]
  | succ n ih => simp only [firstSum, ih, sum_add]

def stencil8 (x : Nat → Nat → Int) (m n r c : Nat) : Int :=
  4*x r c + axis (x r) n c + axis (fun i => x i c) m r

theorem stencil_formula (x : Nat → Nat → Int) (m n r c : Nat) :
    stencil8 x m n r c =
      step8 (x r c) (if r = 0 then 0 else x (r-1) c) (pad (fun i => x i c) m (r+1))
        (if c = 0 then 0 else x r (c-1)) (pad (x r) n (c+1)) := by
  simp only [stencil8, step8, axis]
  omega

theorem stencil_mass (x : Nat → Nat → Int) (m n : Nat) :
    total (stencil8 x (m+1) (n+1)) (m+1) (n+1) =
      8 * total x (m+1) (n+1)
        - firstSum (fun r => x r 0 + x r n) (m+1)
        - firstSum (fun c => x 0 c + x m c) (n+1) := by
  have vert := transpose (fun c => axis (fun i => x i c) (m+1)) (n+1) (m+1)
  have swap := transpose x (m+1) (n+1)
  unfold total at vert swap ⊢
  unfold stencil8
  simp only [sum_add]
  rw [vert]
  simp only [axis_sum, sum_sub, sum_scale, sum_add, swap]
  omega

def rowMajor (x : Nat → Nat → Int) (n i : Nat) : Int := x (i/n) (i%n)

theorem row_sum (x : Nat → Nat → Int) (r n k : Nat) (hk : k ≤ n) :
    firstSum (fun i => rowMajor x n (r*n + i)) k = firstSum (x r) k := by
  induction k with
  | zero => rfl
  | succ k ih =>
    have lt : k < n := hk
    rw [firstSum, ih (by omega), firstSum, rowMajor, Nat.mul_comm r n,
        Nat.mul_add_div (by omega), Nat.div_eq_of_lt lt, Nat.add_zero,
        Nat.mul_add_mod, Nat.mod_eq_of_lt lt]

theorem row_major_total (x : Nat → Nat → Int) (m n : Nat) :
    firstSum (rowMajor x n) (m*n) = total x m n := by
  unfold total
  induction m with
  | zero => simp [firstSum]
  | succ m ih =>
    rw [Nat.succ_mul, Matrix.split, ih, row_sum x m n n (by omega), firstSum]

/-- End-to-end exact reference for any positive rectangular grid. The boundary
terms explain the loss of mass near the zero exterior. Interior impulses have
no boundary penalty, so their numerator contributions are eightfold. -/
theorem stencil_signal (x : Nat → Nat → Int) (m n : Nat) :
    reduce ((m+1)*(n+1)) (rowMajor (stencil8 x (m+1) (n+1)) (n+1)) =
      8 * total x (m+1) (n+1)
        - firstSum (fun r => x r 0 + x r n) (m+1)
        - firstSum (fun c => x 0 c + x m c) (n+1) := by
  rw [reduce_exact, row_major_total, stencil_mass]

end Series32.Reduction
