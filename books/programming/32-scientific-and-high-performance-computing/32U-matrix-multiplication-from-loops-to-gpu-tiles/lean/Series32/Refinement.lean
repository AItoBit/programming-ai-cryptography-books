import Std
import Series32.Mixed

/-! Exact algebra for the 16-row family in 32D. All entries are integer
numerators after clearing a common denominator. Set q = 2^p. Multiplying
the operator by 16q removes every coefficient denominator. The parameter
a is 1 for the original system and 0 for the observed rank-lost matrix.
The rounding event itself is an experimental input to these theorems. -/

namespace Series32.Refinement

abbrev Vec := Fin 16 → Int

def total : {n : Nat} → (Fin n → Int) → Int
  | 0, _ => 0
  | n + 1, x => x 0 + total (fun i : Fin n => x i.succ)

theorem total_affine {n : Nat} (x : Fin n → Int) (m c : Int) :
    total (fun i => m * x i + c) = m * total x + (n : Int) * c := by
  induction n with
  | zero => simp [total]
  | succ n ih =>
    rw [total, ih (fun i : Fin n => x i.succ), total]
    simp only [Int.natCast_succ, Int.mul_add, Int.add_mul, Int.one_mul]
    omega

theorem total_add {n : Nat} (x y : Fin n → Int) :
    total (fun i => x i + y i) = total x + total y := by
  induction n with
  | zero => simp [total]
  | succ n ih =>
    rw [total, ih (fun i : Fin n => x i.succ) (fun i : Fin n => y i.succ), total, total]
    omega

def e : Vec := fun _ => 1
def v : Vec := fun i => if i.val % 2 = 0 then 1 else -1
def plus (x y : Vec) : Vec := fun i => x i + y i
def op (q a : Int) (x : Vec) : Vec := fun i => 16 * q * x i + (a - q) * total x

theorem total_e : total e = 16 := by decide
theorem total_v : total v = 0 := by decide

theorem op_total (q a : Int) (x : Vec) :
    total (op q a x) = 16 * a * total x := by
  unfold op
  rw [total_affine]
  change 16 * q * total x + 16 * ((a - q) * total x) = _
  rw [Int.sub_mul, Int.mul_assoc, Int.mul_assoc, Int.mul_sub]
  omega

theorem along_e (q a : Int) : op q a e = fun _ => 16 * a := by
  funext i
  unfold op
  rw [total_e, Int.mul_comm (a - q), Int.mul_sub]
  simp only [e, Int.mul_one]
  omega

theorem orthogonal (q a : Int) (x : Vec) (hx : total x = 0) :
    op q a x = fun i => 16 * q * x i := by
  funext i
  simp [op, hx]

theorem op_add (q a : Int) (x y : Vec) :
    op q a (plus x y) = plus (op q a x) (op q a y) := by
  funext i
  unfold op plus
  rw [total_add x y]
  simp only [Int.mul_add]
  omega

theorem exact_rhs (q : Int) :
    op q 1 (plus e v) = fun i => 16 + 16 * q * v i := by
  rw [op_add, along_e, orthogonal _ _ _ total_v]
  rfl

theorem nonsingular (q : Int) (hq : q ≠ 0) (x y : Vec)
    (h : op q 1 x = op q 1 y) : x = y := by
  have t := congrArg total h
  rw [op_total, op_total] at t
  have ht : total x = total y := by omega
  funext i
  have hi := congrFun h i
  simp only [op, ht] at hi
  apply Int.eq_of_mul_eq_mul_left (Int.mul_ne_zero (by decide : (16 : Int) ≠ 0) hq)
  omega

theorem rank_loss (q : Int) : e ≠ (fun _ => 0) ∧ op q 0 e = (fun _ => 0) := by
  constructor
  · intro h
    have hi := congrFun h 0
    change (1 : Int) = 0 at hi
    omega
  · rw [along_e]
    rfl

theorem total_const (c : Int) : total (fun _ : Fin 16 => c) = 16 * c := by
  simpa using total_affine e 0 c

/-- Every null vector of the recorded rounded operator is constant. -/
theorem kernel_iff (q : Int) (hq : q ≠ 0) (x : Vec) :
    op q 0 x = (fun _ => 0) ↔ ∃ c : Int, x = (fun _ => c) := by
  constructor
  · intro h
    refine ⟨x 0, ?_⟩
    funext i
    have hi := congrFun h i
    have hz := congrFun h 0
    unfold op at hi hz
    apply Int.eq_of_mul_eq_mul_left (Int.mul_ne_zero (by decide : (16 : Int) ≠ 0) hq)
    omega
  · rintro ⟨c, rfl⟩
    funext i
    unfold op
    change 16 * q * c + (0 - q) * total (fun _ : Fin 16 => c) = 0
    rw [total_const, Int.zero_sub, Int.neg_mul, Int.mul_left_comm q 16, Int.mul_assoc]
    omega

/-- Rounding only A to the rank-lost matrix makes the unrounded b
inconsistent. The rounded operator always has zero output sum. -/
theorem incompatible_rhs (q : Int) (x : Vec) :
    op q 0 x ≠ op q 1 (plus e v) := by
  intro h
  have t := congrArg total h
  rw [op_total, op_total] at t
  unfold plus at t
  rw [total_add, total_e, total_v] at t
  omega

/-- Connect the two-coordinate error model to all sixteen entries. -/
def embed (z : Int × Int) : Vec := fun i => z.2 * v i + z.1

theorem coordinates (q : Int) (z : Int × Int) :
    op q 1 (embed z) = (fun i => 16 * embed (Mixed.mul q z) i) := by
  funext i
  unfold op embed Mixed.mul
  rw [total_affine, total_v]
  change 16 * q * (z.2 * v i + z.1) + (1 - q) * (z.2 * 0 + 16 * z.1) =
    16 * (q * z.2 * v i + z.1)
  rw [Int.mul_zero, Int.zero_add, Int.mul_left_comm (1 - q) 16,
      Int.sub_mul, Int.one_mul]
  simp only [Int.mul_assoc, Int.mul_add, Int.mul_sub]
  omega

theorem norm_squared (z : Int × Int) :
    total (fun i => embed z i * embed z i) = 16 * Mixed.sq z := by
  have expand : (fun i => embed z i * embed z i) =
      (fun i => (z.1 * z.2 + z.2 * z.1) * v i + Mixed.sq z) := by
    funext i
    unfold embed v Mixed.sq
    split <;> simp only [Int.mul_one, Int.mul_neg, Int.mul_add, Int.add_mul,
      Int.neg_mul, Int.neg_neg] <;> omega
  rw [expand, total_affine, total_v, Int.mul_zero, Int.zero_add]
  rfl

def residual (q : Int) (b x : Vec) : Vec := fun i => b i - op q 1 x i

theorem residual_update (q : Int) (b x d : Vec) :
    residual q b (plus x d) = fun i => residual q b x i - op q 1 d i := by
  funext i
  unfold residual
  rw [op_add]
  unfold plus
  omega

theorem exact_correction (q : Int) (hq : q ≠ 0) (x d target : Vec)
    (hd : op q 1 d = residual q (op q 1 target) x) : plus x d = target := by
  apply nonsingular q hq
  rw [op_add, hd]
  funext i
  unfold plus residual
  omega

end Series32.Refinement
