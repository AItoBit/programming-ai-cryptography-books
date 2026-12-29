import Std

namespace Classifier37

structure Point where
  x : Int
  y : Int
  positive : Bool

def training : List Point :=
  [⟨-2, -1, false⟩, ⟨-1, -2, false⟩, ⟨-2, 1, false⟩, ⟨-1, 0, false⟩,
   ⟨2, 1, true⟩, ⟨1, 2, true⟩, ⟨2, -1, true⟩, ⟨1, 0, true⟩]

def heldOut : List Point :=
  [⟨-3, 2, false⟩, ⟨-1, 2, false⟩, ⟨1, -2, true⟩,
   ⟨0, 2, true⟩, ⟨3, 1, true⟩]

def sign (p : Point) : Int := if p.positive then -1 else 1

def originNumerator (rows : List Point) : Int × Int × Int :=
  ((rows.map fun p => sign p * p.x).sum,
   (rows.map fun p => sign p * p.y).sum,
   (rows.map sign).sum)

def score (a b bias : Int) (p : Point) : Int := a * p.x + b * p.y + bias

def predict (s : Int) : Bool := decide (0 ≤ s)

-- The analytic gradient at zero equals this numerator divided by 2 * 8.
theorem originNumerator_training : originNumerator training = (-12, -4, 0) := by
  decide

theorem firstStep_scores :
    heldOut.map (score 3 1 0) = [-7, -1, 1, 2, 10] := by
  decide

theorem firstStep_predictions :
    heldOut.map (fun p => predict (score 3 1 0 p)) = heldOut.map Point.positive := by
  decide

theorem predict_scale (c s : Int) (hc : 0 < c) :
    predict (c * s) = predict s := by
  unfold predict
  have h : 0 ≤ c * s ↔ 0 ≤ s := by
    constructor
    · intro hmul
      by_cases hs : 0 ≤ s
      · exact hs
      ·
        have hslt : s < 0 := by omega
        have := Int.mul_neg_of_pos_of_neg hc hslt
        omega
    · exact Int.mul_nonneg (Int.le_of_lt hc)
  simp [h]

theorem predict_zero : predict 0 = true := by decide

-- Exact control for the numerical checker: x^2 has centered numerator 4*x*h.
theorem quadratic_centered (x h : Int) :
    (x + h) * (x + h) - (x - h) * (x - h) =
      2 * (x * h + h * x) := by
  simp only [Int.add_mul, Int.mul_add, Int.sub_mul, Int.mul_sub]
  omega

-- Every incorrectly signed nonzero score has a positive wrong margin.
theorem positive_wrong_margin (p : Point) (s : Int) (hn : s ≠ 0)
    (hm : predict s ≠ p.positive) : 0 < sign p * s := by
  cases p with
  | mk x y positive =>
    cases positive <;> simp [predict, sign] at * <;> omega

def reflectedPositive (x y : Int) : Point := ⟨-x, -y, true⟩

-- At bias zero the two losses and their sigmoid factors share one argument.
theorem reflected_wrong_margin (a b x y : Int) :
    sign ⟨x, y, false⟩ * score a b 0 ⟨x, y, false⟩ =
    sign (reflectedPositive x y) * score a b 0 (reflectedPositive x y) := by
  simp [sign, score, reflectedPositive, Int.mul_neg]
  omega

-- Once the common factor is chosen, the signed intercept terms cancel.
theorem reflected_intercept (x y factor : Int) :
    sign ⟨x, y, false⟩ * factor +
    sign (reflectedPositive x y) * factor = 0 := by
  simp [sign, reflectedPositive]
  omega

#print axioms originNumerator_training
#print axioms firstStep_scores
#print axioms firstStep_predictions
#print axioms predict_scale
#print axioms predict_zero
#print axioms quadratic_centered
#print axioms positive_wrong_margin
#print axioms reflected_wrong_margin
#print axioms reflected_intercept

end Classifier37
