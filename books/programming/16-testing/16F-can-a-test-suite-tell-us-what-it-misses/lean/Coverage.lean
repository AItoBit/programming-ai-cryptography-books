import Std

namespace CoverageForecast

inductive Region where
  | low | negative | zero | small | middle | high
  deriving DecidableEq, BEq

def region (x : Int) : Region :=
  if x ≤ -100 then .low else if x < 0 then .negative else
  if x = 0 then .zero else if x < 10 then .small else
  if x < 100 then .middle else .high

def unseen (labels : List Region) (x : Int) : Bool := !(labels.contains (region x))

def tally (event : Int → Bool) : List Int → Nat
  | [] => 0
  | x :: xs => (if event x then 1 else 0) + tally event xs

theorem count_subset (samples : List Int) (changed gap : Int → Bool)
    (inside : ∀ x, changed x = true → gap x = true) :
    tally changed samples ≤ tally gap samples := by
  induction samples with
  | nil => exact Nat.le_refl _
  | cons x rest ih =>
    cases h : changed x with
    | false =>
      cases z : gap x <;> simp [tally, h, z] <;> omega
    | true =>
      have z := inside x h
      simp [tally, h, z] <;> omega

def suite : List Int := [-19, -1, 0, 1, 9, 10, 42]
def covered : List Region := suite.map region
def pinhole (x : Int) : Bool := decide (x = 5)
def known (x : Int) : Bool := decide (x = 42)

theorem exact_bands : region (-100) = .low ∧ region (-99) = .negative ∧
    region 9 = .small ∧ region 10 = .middle ∧
    region 99 = .middle ∧ region 100 = .high := by decide

theorem unseen_endpoint : unseen covered (-100) = true ∧ unseen covered 100 = true := by decide

theorem uncovered_tail_count :
    (120 - 100 + 1 : Nat) + (120 - 100 + 1 : Nat) = 42 := by decide

theorem exact_workload_mixture :
    (42 * 15 + 7 * 241 : Nat) = 2317 ∧
    (2 * 241 * 15 : Nat) = 7230 ∧
    (42 * 7230 : Nat) < 2317 * 241 := by decide

theorem pinhole_escape :
    covered.contains (region 5) = true ∧ unseen covered 5 = false ∧
    pinhole 5 = true ∧ tally pinhole suite = 0 := by decide

theorem known_detection : tally known suite = 1 := by decide

#print axioms count_subset
#print axioms exact_bands
#print axioms unseen_endpoint
#print axioms uncovered_tail_count
#print axioms exact_workload_mixture
#print axioms pinhole_escape
#print axioms known_detection

end CoverageForecast
