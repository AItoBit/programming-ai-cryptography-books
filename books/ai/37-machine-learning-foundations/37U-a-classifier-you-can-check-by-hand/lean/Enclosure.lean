import Analysis

open scoped BigOperators

namespace Classifier37.Analysis

noncomputable section

structure Box where
  lo : ℝ
  hi : ℝ

def Box.Covers (b : Box) (x : ℝ) : Prop := b.lo ≤ x ∧ x ≤ b.hi

def Box.point (x : ℝ) : Box := ⟨x, x⟩
def Box.add (b c : Box) : Box := ⟨b.lo + c.lo, b.hi + c.hi⟩
def Box.neg (b : Box) : Box := ⟨-b.hi, -b.lo⟩
def Box.sub (b c : Box) : Box := b.add c.neg
def Box.scale (b : Box) (s : ℝ) : Box :=
  if 0 ≤ s then ⟨s * b.lo, s * b.hi⟩ else ⟨s * b.hi, s * b.lo⟩
def Box.exp (b : Box) : Box := ⟨Real.exp b.lo, Real.exp b.hi⟩
def Box.log (b : Box) : Box := ⟨Real.log b.lo, Real.log b.hi⟩
def Box.reciprocal (b : Box) : Box := ⟨1 / b.hi, 1 / b.lo⟩

/-- Directed rounding may enlarge an interval while preserving inclusion. -/
theorem Box.widen {b c : Box} {x : ℝ}
    (lo : c.lo ≤ b.lo) (hi : b.hi ≤ c.hi) (h : b.Covers x) :
    c.Covers x := ⟨lo.trans h.1, h.2.trans hi⟩

theorem Box.point_covers (x : ℝ) : (Box.point x).Covers x :=
  ⟨le_rfl, le_rfl⟩

theorem Box.add_covers {b c : Box} {x y : ℝ} (h : b.Covers x) (j : c.Covers y) :
    (b.add c).Covers (x + y) :=
  ⟨add_le_add h.1 j.1, add_le_add h.2 j.2⟩

theorem Box.neg_covers {b : Box} {x : ℝ} (h : b.Covers x) :
    b.neg.Covers (-x) :=
  ⟨neg_le_neg h.2, neg_le_neg h.1⟩

theorem Box.sub_covers {b c : Box} {x y : ℝ} (h : b.Covers x) (j : c.Covers y) :
    (b.sub c).Covers (x - y) := Box.add_covers h (Box.neg_covers j)

theorem Box.scale_covers {b : Box} {x : ℝ} (s : ℝ) (h : b.Covers x) :
    (b.scale s).Covers (s * x) := by
  by_cases hs : 0 ≤ s
  · simpa [Box.scale, hs, Box.Covers] using
      And.intro (mul_le_mul_of_nonneg_left h.1 hs) (mul_le_mul_of_nonneg_left h.2 hs)
  · simpa [Box.scale, hs, Box.Covers] using
      And.intro (mul_le_mul_of_nonpos_left h.2 (le_of_not_ge hs))
        (mul_le_mul_of_nonpos_left h.1 (le_of_not_ge hs))

theorem Box.exp_covers {b : Box} {x : ℝ} (h : b.Covers x) :
    b.exp.Covers (Real.exp x) :=
  ⟨Real.exp_le_exp.mpr h.1, Real.exp_le_exp.mpr h.2⟩

theorem Box.log_covers {b : Box} {x : ℝ} (hp : 0 < b.lo) (h : b.Covers x) :
    b.log.Covers (Real.log x) :=
  ⟨Real.log_le_log hp h.1, Real.log_le_log (hp.trans_le h.1) h.2⟩

theorem Box.reciprocal_covers {b : Box} {x : ℝ} (hp : 0 < b.lo) (h : b.Covers x) :
    b.reciprocal.Covers (1 / x) :=
  ⟨one_div_le_one_div_of_le (hp.trans_le h.1) h.2, one_div_le_one_div_of_le hp h.1⟩

def Box.sum {n : ℕ} (b : Fin n → Box) : Box := ⟨∑ i, (b i).lo, ∑ i, (b i).hi⟩

theorem Box.sum_covers {n : ℕ} (b : Fin n → Box) (x : Fin n → ℝ)
    (h : ∀ i, (b i).Covers (x i)) :
    (Box.sum b).Covers (∑ i, x i) := by
  simp only [Box.sum, Box.Covers]
  exact ⟨Finset.sum_le_sum (fun i _ => (h i).1), Finset.sum_le_sum (fun i _ => (h i).2)⟩

def lossBox (b : Box) : Box := ((Box.point 1).add b.exp).log

theorem lossBox_covers {b : Box} {x : ℝ} (h : b.Covers x) :
    (lossBox b).Covers (softplus x) := by
  apply Box.log_covers
  · change 0 < 1 + Real.exp b.lo
    positivity
  · exact Box.add_covers (Box.point_covers 1) (Box.exp_covers h)

def sigmoidBox (b : Box) : Box := ((Box.point 1).add b.neg.exp).reciprocal

theorem sigmoidBox_covers {b : Box} {x : ℝ} (h : b.Covers x) :
    (sigmoidBox b).Covers (logisticSlope x) := by
  have hp : 0 < ((Box.point 1).add b.neg.exp).lo := by
    change 0 < 1 + Real.exp (-b.hi)
    positivity
  have href := Box.reciprocal_covers hp (Box.add_covers (Box.point_covers 1)
    (Box.exp_covers (Box.neg_covers h)))
  have eq : 1 / (1 + Real.exp (-x)) = logisticSlope x := by
    calc
      1 / (1 + Real.exp (-x)) = Real.exp (-softplus (-x)) := by
        unfold softplus
        rw [Real.exp_neg (Real.log _), Real.exp_log (by positivity), one_div]
      _ = logisticSlope x := stableSigmoid x
  exact eq ▸ href

def margin {m : ℕ} (row w : Fin m → ℝ) : ℝ := ∑ j, row j * w j

def marginBox {m : ℕ} (row : Fin m → ℝ) (w : Fin m → Box) : Box :=
  Box.sum (fun j => (w j).scale (row j))

theorem marginBox_covers {m : ℕ} (row w : Fin m → ℝ) (b : Fin m → Box)
    (h : ∀ j, (b j).Covers (w j)) :
    (marginBox row b).Covers (margin row w) :=
  Box.sum_covers _ _ (fun j => Box.scale_covers (row j) (h j))

def batchGradient {n m : ℕ} (rows : Fin n → Fin m → ℝ) (sign : Fin n → ℝ)
    (w : Fin m → ℝ) (j : Fin m) : ℝ :=
  (n : ℝ)⁻¹ * ∑ i, rows i j * (sign i * logisticSlope (sign i * margin (rows i) w))

def gradientBox {n m : ℕ} (rows : Fin n → Fin m → ℝ) (sign : Fin n → ℝ)
    (w : Fin m → Box) (j : Fin m) : Box :=
  (Box.sum (fun i => ((sigmoidBox ((marginBox (rows i) w).scale (sign i))).scale
    (sign i)).scale (rows i j))).scale (n : ℝ)⁻¹

theorem gradientBox_covers {n m : ℕ} (rows : Fin n → Fin m → ℝ)
    (sign : Fin n → ℝ) (w : Fin m → ℝ) (b : Fin m → Box)
    (h : ∀ j, (b j).Covers (w j)) (j : Fin m) :
    (gradientBox rows sign b j).Covers (batchGradient rows sign w j) :=
  Box.scale_covers _ (Box.sum_covers _ _ (fun i =>
    Box.scale_covers _ (Box.scale_covers _ (sigmoidBox_covers
      (Box.scale_covers _ (marginBox_covers (rows i) w b h))))))

def exactFit {n m : ℕ} (rows : Fin n → Fin m → ℝ) (sign : Fin n → ℝ)
    (rate : ℝ) : ℕ → Fin m → ℝ
  | 0 => fun _ => 0
  | k + 1 => fun j =>
    let w := exactFit rows sign rate k
    w j - rate * batchGradient rows sign w j

def enclosedFit {n m : ℕ} (rows : Fin n → Fin m → ℝ) (sign : Fin n → ℝ)
    (rate : ℝ) : ℕ → Fin m → Box
  | 0 => fun _ => Box.point 0
  | k + 1 => fun j =>
    let b := enclosedFit rows sign rate k
    (b j).sub ((gradientBox rows sign b j).scale rate)

/-- Interval propagation encloses the exact recurrence at every iteration.
The positive-size dataset in the laboratory supplies a defined average. -/
theorem fit_enclosed {n m : ℕ} (rows : Fin n → Fin m → ℝ) (sign : Fin n → ℝ)
    (rate : ℝ) (k : ℕ) (j : Fin m) :
    (enclosedFit rows sign rate k j).Covers (exactFit rows sign rate k j) := by
  induction k generalizing j with
  | zero => exact Box.point_covers 0
  | succ k ih =>
    exact Box.sub_covers (ih j) (Box.scale_covers rate
      (gradientBox_covers rows sign _ _ ih j))

theorem heldOut_positive_of_bound {b : Box} {x : ℝ} (h : b.Covers x)
    (hp : 0 ≤ b.lo) : 0 ≤ x := hp.trans h.1

theorem heldOut_negative_of_bound {b : Box} {x : ℝ} (h : b.Covers x)
    (hn : b.hi < 0) : x < 0 := h.2.trans_lt hn

/-- If both endpoints are close to an observed value, every contained value
has the same error bound. -/
theorem Box.distance_le {b : Box} {x observed eps : ℝ} (h : b.Covers x)
    (low : |observed - b.lo| ≤ eps) (high : |observed - b.hi| ≤ eps) :
    |observed - x| ≤ eps := by
  exact abs_le.mpr ⟨((abs_le.mp high).1).trans (sub_le_sub_left h.2 _),
    (sub_le_sub_left h.1 _).trans (abs_le.mp low).2⟩

#print axioms Box.widen
#print axioms Box.add_covers
#print axioms Box.sub_covers
#print axioms Box.scale_covers
#print axioms Box.exp_covers
#print axioms Box.log_covers
#print axioms Box.reciprocal_covers
#print axioms lossBox_covers
#print axioms sigmoidBox_covers
#print axioms marginBox_covers
#print axioms gradientBox_covers
#print axioms fit_enclosed
#print axioms heldOut_positive_of_bound
#print axioms heldOut_negative_of_bound
#print axioms Box.distance_le

end
end Classifier37.Analysis
