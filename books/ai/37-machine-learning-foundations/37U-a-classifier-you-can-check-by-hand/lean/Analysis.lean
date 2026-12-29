import Mathlib.Analysis.SpecialFunctions.Log.Deriv
import Mathlib.Analysis.SpecialFunctions.ExpDeriv
import Mathlib.Analysis.Calculus.Deriv.Slope
import Mathlib.Data.Fin.VecNotation
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.Ring

open scoped BigOperators Topology
open Filter

namespace Classifier37.Analysis

noncomputable section

def softplus (x : ℝ) : ℝ := Real.log (1 + Real.exp x)

def logisticSlope (x : ℝ) : ℝ := Real.exp x / (1 + Real.exp x)

/-- The signed-margin loss has the slope used by the reference gradient. -/
theorem softplus_hasDerivAt (x : ℝ) :
    HasDerivAt softplus (logisticSlope x) x := by
  have hx : 1 + Real.exp x ≠ 0 := by positivity
  have h := (Real.hasDerivAt_log hx).comp x ((Real.hasDerivAt_exp x).const_add 1)
  simpa [softplus, logisticSlope, div_eq_mul_inv, mul_comm] using h

theorem logisticSlope_zero : logisticSlope 0 = 1 / 2 := by
  norm_num [logisticSlope]

/-- Along one weight coordinate the wrong margin is affine. -/
theorem row_hasDerivAt (a b t : ℝ) :
    HasDerivAt (fun u => softplus (a * u + b)) (logisticSlope (a * t + b) * a) t := by
  have h := (softplus_hasDerivAt (a * t + b)).comp t
    (((hasDerivAt_id t).const_mul a).add_const b)
  simpa using h

def meanLoss {n : ℕ} (a b : Fin n → ℝ) (t : ℝ) : ℝ :=
  (∑ i, softplus (a i * t + b i)) / n

/-- This is a coordinate derivative for any positive-sized batch, where
a is the signed feature and b the current wrong margin at t = 0. -/
theorem meanLoss_hasDerivAt {n : ℕ} (a b : Fin n → ℝ) (t : ℝ) :
    HasDerivAt (meanLoss a b) ((∑ i, logisticSlope (a i * t + b i) * a i) / n) t := by
  exact (HasDerivAt.sum (u := Finset.univ) (fun i _ => row_hasDerivAt (a i) (b i) t)).div_const n

theorem meanLoss_first_gradient {n : ℕ} (a : Fin n → ℝ) :
    HasDerivAt (meanLoss a (fun _ => 0)) ((∑ i, (1 / 2 : ℝ) * a i) / n) 0 := by
  simpa only [mul_zero, add_zero, logisticSlope_zero] using
    (meanLoss_hasDerivAt a (fun _ => 0) 0)

/-- The centered loss quotient converges along nonzero exact-real steps. -/
theorem center_tendsto (f : ℝ → ℝ) (x derivative : ℝ)
    (h : HasDerivAt f derivative x) :
    Tendsto (fun t : ℝ => (f (x + t) - f (x - t)) / (2 * t))
      (𝓝[≠] 0) (𝓝 derivative) := by
  have hp : HasDerivAt (fun t : ℝ => f (x + t)) derivative 0 := by
    have hf : HasDerivAt f derivative (x + (0 : ℝ)) := by simpa using h
    simpa [Function.comp_def] using hf.comp 0 ((hasDerivAt_id (0 : ℝ)).const_add x)
  have hm : HasDerivAt (fun t : ℝ => f (x - t)) (-derivative) 0 := by
    have hf : HasDerivAt f derivative (x + -(0 : ℝ)) := by simpa using h
    simpa [Function.comp_def, sub_eq_add_neg] using
      hf.comp 0 ((hasDerivAt_id (0 : ℝ)).neg.const_add x)
  have hcenter : HasDerivAt (fun t : ℝ => (f (x + t) - f (x - t)) / 2)
      derivative 0 := by
    have hb := (hp.sub hm).div_const 2
    convert hb using 1
    ring
  convert hcenter.tendsto_slope_zero using 1
  ext t
  simp only [zero_add, sub_zero, sub_self, smul_eq_mul, div_eq_mul_inv, mul_inv_rev]
  ring

/-- Real analogue of the stable sigmoid formula used by NumPy. -/
theorem stableSigmoid (x : ℝ) :
    Real.exp (-softplus (-x)) = logisticSlope x := by
  unfold softplus logisticSlope
  rw [Real.exp_neg, Real.exp_log (by positivity), Real.exp_neg]
  have h : Real.exp x ≠ 0 := (Real.exp_pos x).ne'
  field_simp
  ring

/-- One mirror pair at fixed feature weights with shared zero-bias margin m. -/
def pairBiasLoss (m b : ℝ) : ℝ := softplus (m + b) + softplus (m - b)

theorem pairBias_zero (m : ℝ) : HasDerivAt (pairBiasLoss m) 0 0 := by
  have hp := row_hasDerivAt 1 m 0
  have hm := row_hasDerivAt (-1) m 0
  simpa [pairBiasLoss, add_comm, sub_eq_add_neg] using hp.add hm

structure Weights where
  x : ℝ
  y : ℝ
  bias : ℝ

/-- Each feature row represents a label-0 observation and its reflected label-1
observation. The array implementation stores both rows separately. -/
def pairedStep {n : ℕ} (xs ys : Fin n → ℝ) (rate : ℝ) (w : Weights) : Weights :=
  let margin i := w.x * xs i + w.y * ys i
  let plus i := logisticSlope (margin i + w.bias)
  let minus i := logisticSlope (margin i - w.bias)
  let denom := (2 * n : ℝ)
  ⟨w.x - rate * ((∑ i, xs i * (plus i + minus i)) / denom),
   w.y - rate * ((∑ i, ys i * (plus i + minus i)) / denom),
   w.bias - rate * ((∑ i, (plus i - minus i)) / denom)⟩

def fitPaired {n : ℕ} (xs ys : Fin n → ℝ) (rate : ℝ) : ℕ → Weights
  | 0 => ⟨0, 0, 0⟩
  | k + 1 => pairedStep xs ys rate (fitPaired xs ys rate k)

theorem pairedStep_zero_bias {n : ℕ} (xs ys : Fin n → ℝ) (rate : ℝ)
    (w : Weights) (h : w.bias = 0) :
    (pairedStep xs ys rate w).bias = 0 := by
  simp [pairedStep, h]

theorem fitPaired_zero_bias {n : ℕ} (xs ys : Fin n → ℝ) (rate : ℝ) (k : ℕ) :
    (fitPaired xs ys rate k).bias = 0 := by
  induction k with
  | zero => rfl
  | succ k ih => exact pairedStep_zero_bias xs ys rate _ ih

def catalogueX : Fin 4 → ℝ := ![-2, -1, -2, -1]
def catalogueY : Fin 4 → ℝ := ![-1, -2, 1, 0]

/-- Exact first update for the eight CSV rows, represented as four mirror pairs. -/
theorem catalogue_first_update :
    fitPaired catalogueX catalogueY 1 1 = ⟨3 / 4, 1 / 4, 0⟩ := by
  norm_num [fitPaired, pairedStep, catalogueX, catalogueY, logisticSlope_zero,
    Fin.sum_univ_succ]

/-- A negative wrong margin improves under positive scaling above one. -/
theorem loss_decreases_along_separator (margin scale : ℝ)
    (hm : margin < 0) (hs : 1 < scale) :
    softplus (scale * margin) < softplus margin := by
  have h : scale * margin < margin := by
    simpa using mul_lt_mul_of_neg_right hs hm
  unfold softplus
  exact Real.strictMonoOn_log
    (show 0 < 1 + Real.exp (scale * margin) by positivity)
    (show 0 < 1 + Real.exp margin by positivity)
    (add_lt_add_left (Real.exp_lt_exp.mpr h) 1)

theorem threshold (x : ℝ) : 1 / 2 ≤ logisticSlope x ↔ 0 ≤ x := by
  unfold logisticSlope
  rw [le_div_iff₀ (by positivity : 0 < 1 + Real.exp x)]
  have h : 1 ≤ Real.exp x ↔ 0 ≤ x := by
    simpa only [Real.exp_zero] using (Real.exp_le_exp : Real.exp 0 ≤ Real.exp x ↔ 0 ≤ x)
  rw [← h]
  constructor <;> intro h' <;> linarith only [h']

/-- The loss of a confidently wrong prediction is close to the wrong margin,
with an exponentially small upper bound on the difference. -/
theorem extreme_loss (x : ℝ) : x ≤ softplus x ∧ softplus x ≤ x + Real.exp (-x) := by
  have he : Real.exp x ≠ 0 := (Real.exp_pos x).ne'
  have hp : 0 < 1 + Real.exp (-x) := by positivity
  have factor : 1 + Real.exp x = Real.exp x * (1 + Real.exp (-x)) := by
    rw [Real.exp_neg]
    field_simp
    ring
  have unfold_loss : softplus x = x + Real.log (1 + Real.exp (-x)) := by
    unfold softplus
    rw [factor, Real.log_mul he hp.ne', Real.log_exp]
  rw [unfold_loss]
  have lower : 0 ≤ Real.log (1 + Real.exp (-x)) := Real.log_nonneg (by linarith [Real.exp_pos (-x)])
  have upper := Real.log_le_sub_one_of_pos hp
  constructor <;> linarith only [lower, upper]

#print axioms softplus_hasDerivAt
#print axioms row_hasDerivAt
#print axioms meanLoss_hasDerivAt
#print axioms meanLoss_first_gradient
#print axioms center_tendsto
#print axioms stableSigmoid
#print axioms pairBias_zero
#print axioms pairedStep_zero_bias
#print axioms fitPaired_zero_bias
#print axioms catalogue_first_update
#print axioms loss_decreases_along_separator
#print axioms threshold
#print axioms extreme_loss

end

end Classifier37.Analysis
