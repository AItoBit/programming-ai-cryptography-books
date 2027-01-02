import Std

namespace MatchedDesign

structure Project where
  pre : Int
  trend : Int
  effect : Int

def Project.untreated (p : Project) : Int := p.pre + p.trend
def Project.post (p : Project) : Int := p.untreated + p.effect
def change (p : Project) : Int := p.post - p.pre
def pairDelta (t c : Project) : Int := change t - change c

theorem change_decomposition (p : Project) : change p = p.trend + p.effect := by
  unfold change Project.post Project.untreated
  omega

theorem pair_bias (t c : Project) (h : c.effect = 0) :
    pairDelta t c = t.effect + (t.trend - c.trend) := by
  simp only [pairDelta, change_decomposition]
  omega

theorem equal_trend_identifies (t c : Project) (h : c.effect = 0) (trend : t.trend = c.trend) :
    pairDelta t c = t.effect := by
  rw [pair_bias t c h, trend]
  omega

structure Control where
  id : Nat
  tier : Nat
  baseline : Int

def choose (tier : Nat) (baseline : Int) (rows : List Control) : Option Control :=
  let candidates := rows.filter (·.tier == tier)
  candidates.foldl (fun best row =>
    match best with
    | none => some row
    | some old =>
      let gap := (baseline - row.baseline).natAbs
      let oldGap := (baseline - old.baseline).natAbs
      if gap < oldGap ∨ (gap = oldGap ∧ row.id < old.id) then some row else best) none

theorem no_support (tier : Nat) (baseline : Int) (rows : List Control)
    (h : rows.filter (·.tier == tier) = []) :
    choose tier baseline rows = none := by
  simp [choose, h]

def controls : List Control := [⟨3, 0, 12⟩, ⟨2, 0, 8⟩, ⟨5, 2, 10⟩]

theorem tie_solution : (choose 0 10 controls).map Control.id = some 2 := by decide
theorem overlap_solution : (choose 1 10 controls).map Control.id = none := by decide
theorem simple_solution : pairDelta ⟨10, 3, 7⟩ ⟨8, 3, 0⟩ = 7 := by decide
theorem hidden_solution : pairDelta ⟨5, 9, 8⟩ ⟨5, 3, 0⟩ = 14 := by decide

def pairSum (pairs : List (Project × Project)) : Int :=
  (pairs.map fun (t, c) => pairDelta t c).sum

def truthSum (pairs : List (Project × Project)) : Int :=
  (pairs.map fun (t, _) => t.effect).sum

theorem equal_trend_sum (pairs : List (Project × Project))
    (h : ∀ x ∈ pairs, x.2.effect = 0 ∧ x.1.trend = x.2.trend) :
    pairSum pairs = truthSum pairs := by
  induction pairs with
  | nil => rfl
  | cons head tail ih =>
    have atHead := h head (by simp)
    have atTail : ∀ x ∈ tail, x.2.effect = 0 ∧ x.1.trend = x.2.trend := by
      intro x hx
      exact h x (by simp [hx])
    have one := equal_trend_identifies head.1 head.2 atHead.1 atHead.2
    simp only [pairSum, truthSum, List.map_cons, List.sum_cons] at *
    rw [one, ih atTail]

#print axioms change_decomposition
#print axioms pair_bias
#print axioms equal_trend_identifies
#print axioms no_support
#print axioms tie_solution
#print axioms overlap_solution
#print axioms simple_solution
#print axioms hidden_solution
#print axioms equal_trend_sum

end MatchedDesign
