import Init
import Lean.Elab.Tactic.Omega

namespace NumberShape

set_option exponentiation.threshold 5000
set_option maxRecDepth 6000

def exactDot (xy : List (Int × Int)) : Int :=
  (xy.map (fun (x,y) => x*y)).sum

theorem exactDotAppend (a b : List (Int × Int)) :
    exactDot (a ++ b) = exactDot a + exactDot b := by
  induction a with
  | nil => simp [exactDot]
  | cons p xs ih =>
    simp only [List.cons_append, exactDot, List.map_cons, List.sum_cons] at *
    rw [ih, Int.add_assoc]

def roundGrid (step n : Nat) : Nat :=
  let q := n / step
  let r := n % step
  if 2*r < step then step*q
  else if step < 2*r then step*(q+1)
  else if q % 2 = 0 then step*q else step*(q+1)

theorem tieGridEven (step n : Nat) (tie : 2 * (n % step) = step)
    (even : (n / step) % 2 = 0) : roundGrid step n = step * (n / step) := by
  simp [roundGrid, tie, even]

theorem tieGridOdd (step n : Nat) (tie : 2 * (n % step) = step)
    (odd : (n / step) % 2 ≠ 0) : roundGrid step n = step * (n / step + 1) := by
  simp [roundGrid, tie, odd]

-- Integral model for |n| < 2^55; below 2^53 integers are representable.
def roundInteger (n : Int) : Int :=
  let a := n.natAbs
  if a < 2^53 then n
  else
    let out := roundGrid (if a < 2^54 then 2 else 4) a
    if n < 0 then -(Int.ofNat out) else Int.ofNat out

def roundedAdd (a b : Int) : Int := roundInteger (a+b)

def forward (xs : List Int) : Int := xs.foldl roundedAdd 0

def reverse (xs : List Int) : Int := forward xs.reverse

def pairwise : Nat → List Int → Int
  | 0, _ => 0
  | _+1, [] => 0
  | _+1, [x] => x
  | n+1, a::b::xs =>
    let terms := a::b::xs
    let mid := terms.length / 2
    roundedAdd (pairwise n (terms.take mid)) (pairwise n (terms.drop mid))

def correctedStep (tc : Int × Int) (x : Int) : Int × Int :=
  let (total, correction) := tc
  let next := roundedAdd total x
  let residual := if total.natAbs ≥ x.natAbs then
    roundedAdd (roundedAdd total (-next)) x
  else
    roundedAdd (roundedAdd x (-next)) total
  (next, roundedAdd correction residual)

def neumaier (xs : List Int) : Int :=
  let (total, correction) := xs.foldl correctedStep (0,0)
  roundedAdd total correction

-- Algebraic identity conditional on computing the residual exactly.
theorem recoverResidual (total x next : Int) :
    next + (if total.natAbs ≥ x.natAbs then (total-next)+x else (x-next)+total) =
    total + x := by
  split <;> omega

def boundary : Int := 2^53

theorem neighboringGrids :
    roundInteger (boundary + 1) = boundary ∧
    roundInteger (-boundary + 1) = -boundary + 1 ∧
    roundInteger (-(2^54) + 1) = -(2^54) := by decide

theorem orderMatters :
    ([boundary,1,-boundary] : List Int).sum = 1 ∧
    forward [boundary,1,-boundary] = 0 ∧ reverse [boundary,1,-boundary] = 1 ∧
    pairwise 3 [boundary,1,-boundary] = 1 ∧ neumaier [boundary,1,-boundary] = 1 := by decide

theorem doubleBoundary :
    ([2^54,1,-(2^54)] : List Int).sum = 1 ∧
    forward [2^54,1,-(2^54)] = 0 ∧ reverse [2^54,1,-(2^54)] = 0 ∧
    pairwise 3 [2^54,1,-(2^54)] = 0 ∧ neumaier [2^54,1,-(2^54)] = 1 := by decide

theorem balancedTreeCanLose :
    ([boundary,1,-boundary,1] : List Int).sum = 2 ∧
    forward [boundary,1,-boundary,1] = 1 ∧ reverse [boundary,1,-boundary,1] = 2 ∧
    pairwise 4 [boundary,1,-boundary,1] = 1 ∧ neumaier [boundary,1,-boundary,1] = 2 := by decide

theorem zeroReference :
    ([boundary,1,-boundary,-1] : List Int).sum = 0 ∧
    forward [boundary,1,-boundary,-1] = -1 ∧ reverse [boundary,1,-boundary,-1] = 1 := by decide

-- Units of 2^-54 around one. The exact product is 2^54 - 1 in these units.
theorem productTie :
    (2^27+1) * (2^27-1) = (2^54-1 : Nat) ∧
    roundGrid 2 (2^54-1) = 2^54 := by decide

-- In units of 2^-2148 the least binary64 subnormal is 2^1074.
theorem minimalProductUnderflows : roundGrid (2^1074) 1 = 0 := by decide

theorem subnormalQuantum :
    ([1,1,-1] : List Int).sum = 1 ∧ forward [1,1,-1] = 1 := by decide

theorem sumAbsBound (xs : List Int) (m : Nat) (h : ∀ x ∈ xs, Int.natAbs x ≤ m) :
    xs.sum.natAbs ≤ xs.length * m := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    have hx := h x (List.mem_cons.mpr (Or.inl rfl))
    have hxs := ih (fun t ht => h t (List.mem_cons.mpr (Or.inr ht)))
    simp only [List.sum_cons, List.length_cons, Nat.add_mul, Nat.one_mul]
    have ht := Int.natAbs_add_le x xs.sum
    omega

-- A binary64 operand is expressed in units of 2^-1074.
-- The strict coefficient bound follows from |x| < 2^1024.
theorem productCoefficientBound (x y : Int) (hx : x.natAbs < 2^2098)
    (hy : y.natAbs < 2^2098) : (x*y).natAbs ≤ (2^4196 : Nat)-1 := by
  rw [Int.natAbs_mul]
  have hm : x.natAbs * y.natAbs < 2^2098 * 2^2098 :=
    Nat.lt_of_le_of_lt (Nat.mul_le_mul_right y.natAbs (Nat.le_of_lt hx))
      (Nat.mul_lt_mul_of_pos_left hy (by decide))
  have he : (2^2098 : Nat) * 2^2098 = 2^4196 := by decide
  rw [he] at hm
  omega

theorem referencePrecision (xs : List Int) (n : xs.length ≤ 64)
    (h : ∀ x ∈ xs, x.natAbs ≤ (2^4196 : Nat)-1) :
    xs.sum.natAbs < 2^4202 ∧ xs.sum.natAbs < 2^4608 := by
  have h1 := sumAbsBound xs (2^4196-1) h
  have h2 := Nat.mul_le_mul_right (2^4196-1) n
  have h3 : (64 : Nat) * (2^4196-1) < 2^4202 := by decide
  have h4 : (2 : Nat)^4202 < 2^4608 := by decide
  exact ⟨Nat.lt_of_le_of_lt (Nat.le_trans h1 h2) h3,
    Nat.lt_trans (Nat.lt_of_le_of_lt (Nat.le_trans h1 h2) h3) h4⟩

theorem errorPrecision (dot observed : Int) (hd : dot.natAbs < 2^4202)
    (ho : observed.natAbs < 2^4202) : (observed-dot).natAbs < 2^4608 := by
  have ht := Int.natAbs_add_le observed (-dot)
  simp only [Int.natAbs_neg, ← Int.sub_eq_add_neg] at ht
  have hb : (2 : Nat)^4202 + 2^4202 < 2^4608 := by decide
  omega

#print axioms exactDotAppend
#print axioms tieGridEven
#print axioms tieGridOdd
#print axioms recoverResidual
#print axioms neighboringGrids
#print axioms orderMatters
#print axioms doubleBoundary
#print axioms balancedTreeCanLose
#print axioms zeroReference
#print axioms productTie
#print axioms minimalProductUnderflows
#print axioms subnormalQuantum
#print axioms sumAbsBound
#print axioms productCoefficientBound
#print axioms referencePrecision
#print axioms errorPrecision

end NumberShape
