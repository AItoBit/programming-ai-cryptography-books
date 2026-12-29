import Analysis
import Mathlib.Analysis.Calculus.MeanValue

open scoped BigOperators
open Set

namespace Classifier37.Analysis

noncomputable section

private theorem abs_increment_le {f g : ℝ → ℝ} {h M : ℝ}
    (hd : ∀ x, HasDerivAt f (g x) x)
    (bound : ∀ x ∈ Icc 0 h, |g x| ≤ M)
    {t : ℝ} (ht : t ∈ Icc 0 h) : |f t - f 0| ≤ M * t := by
  simpa only [Real.norm_eq_abs, sub_zero] using
    norm_image_sub_le_of_norm_deriv_le_segment'
      (fun x (_ : x ∈ Icc 0 h) => (hd x).hasDerivWithinAt)
      (fun x hx => by simpa only [Real.norm_eq_abs] using bound x ⟨hx.1, hx.2.le⟩) t ht

private theorem triple_bound {f g k l : ℝ → ℝ} {h M : ℝ}
    (hh : 0 ≤ h) (hM : 0 ≤ M)
    (hf : ∀ x, HasDerivAt f (g x) x) (hg : ∀ x, HasDerivAt g (k x) x)
    (hk : ∀ x, HasDerivAt k (l x) x) (hf0 : f 0 = 0) (hg0 : g 0 = 0)
    (hk0 : k 0 = 0) (hl : ∀ x ∈ Icc 0 h, |l x| ≤ M) :
    |f h| ≤ M * h ^ 3 := by
  have bk : ∀ t ∈ Icc 0 h, |k t| ≤ M * h := by
    intro t ht
    have r := abs_increment_le hk hl ht
    rw [hk0, sub_zero] at r
    exact r.trans (mul_le_mul_of_nonneg_left ht.2 hM)
  have bg : ∀ t ∈ Icc 0 h, |g t| ≤ M * h * h := by
    intro t ht
    have r := abs_increment_le hg bk ht
    rw [hg0, sub_zero] at r
    exact r.trans (mul_le_mul_of_nonneg_left ht.2 (mul_nonneg hM hh))
  have r := abs_increment_le hf bg (right_mem_Icc.mpr hh)
  rw [hf0, sub_zero] at r
  convert r using 1
  ring

private theorem shifted {f : ℝ → ℝ} {v x t : ℝ} (h : HasDerivAt f v (x + t)) :
    HasDerivAt (fun u => f (x + u)) v t := by
  simpa [Function.comp_def] using h.comp t ((hasDerivAt_id t).const_add x)

private theorem reflected {f : ℝ → ℝ} {v x t : ℝ} (h : HasDerivAt f v (x - t)) :
    HasDerivAt (fun u => f (x - u)) (-v) t := by
  have h' : HasDerivAt f v (x + -t) := by simpa [sub_eq_add_neg] using h
  simpa [Function.comp_def, sub_eq_add_neg] using
    h'.comp t ((hasDerivAt_id t).neg.const_add x)

/-- A centered quotient has error at most M h² under a global third
derivative bound. Three applications of the mean value estimate give
this conservative constant without introducing a choice of Taylor points. -/
theorem centered_error_bound {f d1 d2 d3 : ℝ → ℝ} (x h M : ℝ)
    (hh : 0 < h) (hM : 0 ≤ M)
    (hf : ∀ t, HasDerivAt f (d1 t) t)
    (hd1 : ∀ t, HasDerivAt d1 (d2 t) t)
    (hd2 : ∀ t, HasDerivAt d2 (d3 t) t)
    (bound : ∀ t, |d3 t| ≤ M) :
    |(f (x + h) - f (x - h)) / (2 * h) - d1 x| ≤ M * h ^ 2 := by
  let e (t : ℝ) := (f (x + t) - f (x - t)) / 2 - d1 x * t
  let e1 (t : ℝ) := (d1 (x + t) + d1 (x - t)) / 2 - d1 x
  let e2 (t : ℝ) := (d2 (x + t) - d2 (x - t)) / 2
  let e3 (t : ℝ) := (d3 (x + t) + d3 (x - t)) / 2
  have de : ∀ t, HasDerivAt e (e1 t) t := by
    intro t
    simpa [e, e1, sub_eq_add_neg] using
      ((((shifted (hf (x + t))).sub (reflected (hf (x - t)))).div_const 2).sub
        ((hasDerivAt_id t).const_mul (d1 x)))
  have de1 : ∀ t, HasDerivAt e1 (e2 t) t := by
    intro t
    simpa [e1, e2, sub_eq_add_neg] using
      ((((shifted (hd1 (x + t))).add (reflected (hd1 (x - t)))).div_const 2).sub_const (d1 x))
  have de2 : ∀ t, HasDerivAt e2 (e3 t) t := by
    intro t
    simpa [e2, e3, sub_eq_add_neg] using
      (((shifted (hd2 (x + t))).sub (reflected (hd2 (x - t)))).div_const 2)
  have b3 : ∀ t ∈ Icc 0 h, |e3 t| ≤ M := by
    intro t _
    have ht := abs_add_le (d3 (x + t)) (d3 (x - t))
    dsimp [e3]
    rw [abs_div, abs_of_nonneg (by norm_num : (0 : ℝ) ≤ 2)]
    linarith [bound (x + t), bound (x - t)]
  have e1zero : e1 0 = 0 := by simp [e1]
  have r := triple_bound hh.le hM de de1 de2 (by simp [e]) e1zero (by simp [e2]) b3
  have eq : (f (x + h) - f (x - h)) / (2 * h) - d1 x = e h / h := by
    dsimp [e]
    field_simp
    ring
  rw [eq, abs_div, abs_of_pos hh, div_le_iff₀ hh]
  convert r using 1
  ring

private def curvature (x : ℝ) := logisticSlope x * (1 - logisticSlope x)
private def skew (x : ℝ) := curvature x * (1 - 2 * logisticSlope x)

private theorem sigmoid_derivative (x : ℝ) : HasDerivAt logisticSlope (curvature x) x := by
  have hx : 1 + Real.exp x ≠ 0 := by positivity
  have e := Real.hasDerivAt_exp x
  have hh := e.div (e.const_add 1) hx
  unfold curvature logisticSlope
  convert hh using 1
  field_simp
  ring

private theorem curvature_derivative (x : ℝ) : HasDerivAt curvature (skew x) x := by
  have h := sigmoid_derivative x
  have hh := h.mul ((hasDerivAt_const x (1 : ℝ)).sub h)
  unfold curvature skew
  convert hh using 1
  ring

private theorem skew_bound (x : ℝ) : |skew x| ≤ 1 / 4 := by
  have hp : 0 ≤ logisticSlope x := by unfold logisticSlope; positivity
  have hp' : logisticSlope x ≤ 1 := by
    unfold logisticSlope
    rw [div_le_iff₀ (by positivity : 0 < 1 + Real.exp x)]
    linarith
  have hc : 0 ≤ curvature x := mul_nonneg hp (by linarith)
  have hc' : curvature x ≤ 1 / 4 := by
    unfold curvature
    nlinarith [sq_nonneg (logisticSlope x - 1 / 2)]
  have hunit : |1 - 2 * logisticSlope x| ≤ 1 := abs_le.mpr ⟨by linarith, by linarith⟩
  rw [skew, abs_mul, abs_of_nonneg hc]
  have hmul := mul_le_mul_of_nonneg_left hunit hc
  rw [mul_one] at hmul
  exact hmul.trans hc'

def batchD1 {n : ℕ} (a b : Fin n → ℝ) (t : ℝ) :=
  (∑ i, logisticSlope (a i * t + b i) * a i) / n

def batchD2 {n : ℕ} (a b : Fin n → ℝ) (t : ℝ) :=
  (∑ i, curvature (a i * t + b i) * (a i)^2) / n

def batchD3 {n : ℕ} (a b : Fin n → ℝ) (t : ℝ) :=
  (∑ i, skew (a i * t + b i) * (a i)^3) / n

private theorem hasDeriv_batchD1 {n : ℕ} (a b : Fin n → ℝ) (t : ℝ) :
    HasDerivAt (batchD1 a b) (batchD2 a b t) t := by
  have h i : HasDerivAt (fun u => logisticSlope (a i * u + b i) * a i)
      (curvature (a i * t + b i) * (a i)^2) t := by
    have d := ((sigmoid_derivative (a i * t + b i)).comp t
      (((hasDerivAt_id t).const_mul (a i)).add_const (b i))).mul_const (a i)
    convert d using 1
    simp
    ring
  exact (HasDerivAt.sum (u := Finset.univ) (fun i _ => h i)).div_const n

private theorem hasDeriv_batchD2 {n : ℕ} (a b : Fin n → ℝ) (t : ℝ) :
    HasDerivAt (batchD2 a b) (batchD3 a b t) t := by
  have h i : HasDerivAt (fun u => curvature (a i * u + b i) * (a i)^2)
      (skew (a i * t + b i) * (a i)^3) t := by
    have d := ((curvature_derivative (a i * t + b i)).comp t
      (((hasDerivAt_id t).const_mul (a i)).add_const (b i))).mul_const ((a i)^2)
    convert d using 1
    simp
    ring
  exact (HasDerivAt.sum (u := Finset.univ) (fun i _ => h i)).div_const n

private theorem bound_batchD3 {n : ℕ} (hn : 0 < n) (a b : Fin n → ℝ)
    (ha : ∀ i, |a i| ≤ 2) (t : ℝ) : |batchD3 a b t| ≤ 2 := by
  have hn' : (0 : ℝ) < n := by exact_mod_cast hn
  unfold batchD3
  rw [abs_div, abs_of_pos hn', div_le_iff₀ hn']
  calc
    |∑ i, skew (a i * t + b i) * (a i)^3| ≤
        ∑ i, |skew (a i * t + b i) * (a i)^3| := Finset.abs_sum_le_sum_abs _ _
    _ ≤ ∑ _i : Fin n, (2 : ℝ) := by
      apply Finset.sum_le_sum
      intro i _
      rw [abs_mul, abs_pow]
      calc
        |skew (a i * t + b i)| * |a i| ^ 3 ≤ (1 / 4 : ℝ) * 2 ^ 3 :=
          mul_le_mul (skew_bound _) (pow_le_pow_left₀ (abs_nonneg _) (ha i) 3)
            (pow_nonneg (abs_nonneg _) _) (by norm_num)
        _ = 2 := by norm_num
    _ = 2 * n := by simp [mul_comm]

/-- The catalogue's feature and intercept magnitudes are bounded by two.
This bound is uniform over check points and all exact-real base margins. -/
theorem batch_centered_error {n : ℕ} (hn : 0 < n) (a b : Fin n → ℝ)
    (ha : ∀ i, |a i| ≤ 2) (x h : ℝ) (hh : 0 < h) :
    |(meanLoss a b (x + h) - meanLoss a b (x - h)) / (2 * h) - batchD1 a b x|
      ≤ 2 * h ^ 2 :=
  centered_error_bound x h 2 hh (by norm_num) (meanLoss_hasDerivAt a b)
    (hasDeriv_batchD1 a b) (hasDeriv_batchD2 a b) (bound_batchD3 hn a b ha)

theorem catalogue_step_bound {n : ℕ} (hn : 0 < n) (a b : Fin n → ℝ)
    (ha : ∀ i, |a i| ≤ 2) (x : ℝ) :
    |(meanLoss a b (x + 1 / 100000) - meanLoss a b (x - 1 / 100000)) /
      (2 * (1 / 100000)) - batchD1 a b x| ≤ 2 / 10000000000 := by
  convert batch_centered_error hn a b ha x (1 / 100000) (by norm_num) using 1
  norm_num

/-- The real truncation bound and three error budgets together bound a
reported quotient. The budgets are hypotheses about numerical evaluation. -/
theorem centered_with_eval_error
    (fplus fminus plus minus reported derivative h trunc dp dm rounding : ℝ)
    (hh : 0 < h)
    (hTrunc : |(fplus - fminus) / (2 * h) - derivative| ≤ trunc)
    (hplus : |plus - fplus| ≤ dp) (hminus : |minus - fminus| ≤ dm)
    (hround : |reported - (plus - minus) / (2 * h)| ≤ rounding) :
    |reported - derivative| ≤ trunc + (dp + dm) / (2 * h) + rounding := by
  let approx := (plus - minus) / (2 * h)
  let exactValue := (fplus - fminus) / (2 * h)
  have numer : |(plus - fplus) - (minus - fminus)| ≤ dp + dm := by
    calc
      _ = |(plus - fplus) + -(minus - fminus)| := by rw [sub_eq_add_neg (plus - fplus)]
      _ ≤ |plus - fplus| + |-(minus - fminus)| := abs_add_le _ _
      _ ≤ dp + dm := by rw [abs_neg]; exact add_le_add hplus hminus
  have delta : |approx - exactValue| ≤ (dp + dm) / (2 * h) := by
    have eq : approx - exactValue = ((plus - fplus) - (minus - fminus)) / (2 * h) := by
      dsimp [approx, exactValue]
      rw [← sub_div]
      congr 1
      ring
    rw [eq, abs_div, abs_of_pos (by positivity : 0 < 2 * h)]
    exact div_le_div_of_nonneg_right numer (by positivity)
  calc
    |reported - derivative| ≤ |reported - approx| + |approx - derivative| := abs_sub_le _ _ _
    _ ≤ rounding + ((dp + dm) / (2 * h) + trunc) := by
      exact add_le_add hround ((abs_sub_le approx exactValue derivative).trans (add_le_add delta hTrunc))
    _ = _ := by ring

#print axioms centered_error_bound
#print axioms batch_centered_error
#print axioms catalogue_step_bound
#print axioms centered_with_eval_error

end
end Classifier37.Analysis
