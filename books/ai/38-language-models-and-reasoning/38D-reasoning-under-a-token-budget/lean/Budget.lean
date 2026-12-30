import Init

namespace Reasoning38

def charge (xs : List Nat) := xs.foldr (· + ·) 0

def collect (remaining : Nat) : List Nat → List Nat
  | [] => []
  | cost :: costs =>
    if cost ≤ remaining then cost :: collect (remaining - cost) costs else []

theorem collect_prefix (remaining : Nat) (costs : List Nat) :
    ∃ rest, collect remaining costs ++ rest = costs := by
  induction costs generalizing remaining with
  | nil => exact ⟨[], rfl⟩
  | cons c cs ih =>
    by_cases h : c ≤ remaining
    · have ⟨rest, hr⟩ := ih (remaining - c)
      exact ⟨rest, by simp [collect, h, hr]⟩
    · exact ⟨c :: cs, by simp [collect, h]⟩

theorem collect_charge (remaining : Nat) (costs : List Nat) :
    charge (collect remaining costs) ≤ remaining := by
  induction costs generalizing remaining with
  | nil => simp [collect, charge]
  | cons c cs ih =>
    by_cases h : c ≤ remaining
    · have step := ih (remaining - c)
      simp [collect, h, charge] at step ⊢
      omega
    · simp [collect, h, charge]

def charged (prompt cap : Nat) (costs : List Nat) :=
  if prompt ≤ cap then prompt + charge (collect (cap - prompt) costs) else 0

theorem full_budget (prompt cap : Nat) (costs : List Nat) :
    charged prompt cap costs ≤ cap := by
  by_cases h : prompt ≤ cap
  · have t := collect_charge (cap - prompt) costs
    simp [charged, h]
    omega
  · simp [charged, h]

theorem exercise_exact_fit :
    charged 2 4 [2, 2] = 4 ∧ collect 2 [2, 2] = [2] := by decide

theorem exercise_abstention :
    charged 2 1 [2] = 0 ∧ collect 0 [2] = [] := by decide

theorem nonzero_residue_fault (a d m : Int) (hl : 0 < d) (hu : d < m) :
    (a + d) % m ≠ a % m := by
  intro eq
  have t := Int.emod_eq_emod_iff_emod_sub_eq_zero.mp eq
  have cancel : a + d - a = d := by omega
  rw [cancel, Int.emod_eq_of_lt (by omega) hu] at t
  omega

theorem exercise_shift_fault : (24 + 2 : Int) % 7 ≠ (24 : Int) % 7 := by decide

def trainingTemplates := [0, 1, 2, 3]
def testTemplates := [6, 7, 8]

theorem split_disjoint (i : Nat) (h : i ∈ trainingTemplates) : i ∉ testTemplates := by
  simp [trainingTemplates, testTemplates] at h ⊢
  omega

def plurality (pool : List Nat) : Option Nat :=
  match pool with
  | [] => none
  | first :: _ =>
    some (pool.foldl (fun winner x =>
      if pool.count winner < pool.count x then x else winner) first)

theorem exercise_vote_tie : plurality [2, 1] = some 2 := by decide

theorem plurality_returns_member (pool : List Nat) (x : Nat)
    (h : plurality pool = some x) : x ∈ pool := by
  cases pool with
  | nil => simp [plurality] at h
  | cons first tail =>
    have inv (remaining : List Nat) (base : Nat) (hb : base ∈ first :: tail)
        (hr : ∀ a ∈ remaining, a ∈ first :: tail) :
        remaining.foldl (fun winner a =>
          if (first :: tail).count winner < (first :: tail).count a then a else winner) base ∈
            first :: tail := by
      induction remaining generalizing base with
      | nil => exact hb
      | cons a rest ih =>
        have ha := hr a (by simp)
        have after : ∀ v ∈ rest, v ∈ first :: tail := by
          intro v hv
          exact hr v (by simp [hv])
        simp only [List.foldl_cons]
        apply ih
        · split <;> assumption
        · exact after
    have result := inv (first :: tail) first (by simp) (by intro a ha; exact ha)
    simp only [plurality, Option.some.injEq] at h
    simpa only [h] using result

/-- Compare verified answers per token by exact cross-products. -/
def moreEfficient (verifiedA costA verifiedB costB : Nat) : Prop :=
  verifiedB * costA < verifiedA * costB

theorem exercise_budget_ratio :
    moreEfficient 6 60 7 90 := by
  unfold moreEfficient
  decide

theorem same_cost_order (a b cost : Nat) (hp : 0 < cost) :
    moreEfficient a cost b cost ↔ b < a := by
  unfold moreEfficient
  exact Nat.mul_lt_mul_right hp

end Reasoning38
