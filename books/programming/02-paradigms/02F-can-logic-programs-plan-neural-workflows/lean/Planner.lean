import Init

namespace TensorPlans

structure Graph where
  capacity : Nat
  outputs : List Nat
  inputs : List Nat

def nodes (g : Graph) := List.range g.outputs.length

def pending (g : Graph) (chosen : List Nat) (j : Nat) : Bool :=
  (nodes g).any (fun k => !(chosen.contains k) && (g.inputs[k]?.getD 0).testBit j)

def live (g : Graph) (chosen : List Nat) : Nat :=
  ((chosen.filter (pending g chosen)).map (fun i => g.outputs[i]?.getD 0)).sum

def peakAt (g : Graph) (chosen : List Nat) (j : Nat) : Nat :=
  live g chosen + g.outputs[j]?.getD 0

def allowed (g : Graph) (chosen : List Nat) (j : Nat) : Bool :=
  !(chosen.contains j) &&
    (nodes g).all (fun i => !(g.inputs[j]?.getD 0).testBit i || chosen.contains i) &&
    decide (peakAt g chosen j ≤ g.capacity)

def choices (g : Graph) (chosen : List Nat) := (nodes g).filter (allowed g chosen)

def search (g : Graph) : Nat → List Nat → List (List Nat)
  | 0, chosen => if chosen.length = g.outputs.length then [[]] else []
  | n+1, chosen =>
    (choices g chosen).flatMap (fun j => (search g n (j::chosen)).map (List.cons j))

def certificate (g : Graph) : Nat → List Nat → List Nat → Bool
  | 0, chosen, [] => decide (chosen.length = g.outputs.length)
  | n+1, chosen, j::rest => (choices g chosen).contains j && certificate g n (j::chosen) rest
  | _, _, _ => false

theorem exactSearch (g : Graph) (n : Nat) (chosen plan : List Nat) :
    plan ∈ search g n chosen ↔ certificate g n chosen plan = true := by
  induction n generalizing chosen plan with
  | zero =>
    cases plan <;> by_cases h : chosen.length = g.outputs.length <;> simp [search, certificate, h]
  | succ n ih =>
    cases plan with
    | nil => simp [search, certificate, List.mem_flatMap, List.mem_map]
    | cons j tail =>
      simp only [search, certificate, List.mem_flatMap, List.mem_map, List.cons.injEq,
        Bool.and_eq_true, List.contains_iff_mem]
      constructor
      · rintro ⟨q, hq, p, hp, rfl, rfl⟩
        exact ⟨hq,(ih (q::chosen) p).mp hp⟩
      · rintro ⟨hj, ht⟩
        exact ⟨j,hj,tail,(ih (j::chosen) tail).mpr ht,rfl,rfl⟩

theorem firstSound (g : Graph) (n : Nat) (chosen plan : List Nat)
    (h : (search g n chosen).head? = some plan) :
    certificate g n chosen plan = true := by
  apply (exactSearch g n chosen plan).mp
  generalize hr : search g n chosen = xs at h ⊢
  cases xs with
  | nil => simp at h
  | cons first rest =>
    simp at h
    exact List.mem_cons.mpr (Or.inl h.symm)

theorem capacityGuard (g : Graph) (chosen : List Nat) (j : Nat)
    (h : j ∈ choices g chosen) : peakAt g chosen j ≤ g.capacity := by
  have ht := (List.mem_filter.mp h).2
  unfold allowed at ht
  exact of_decide_eq_true (Bool.and_eq_true_iff.mp ht).2

theorem choicePersists (g : Graph) (chosen : List Nat) (j cap : Nat)
    (raised : g.capacity ≤ cap) (h : j ∈ choices g chosen) :
    j ∈ choices { g with capacity := cap } chosen := by
  have parts := List.mem_filter.mp h
  have rules := Bool.and_eq_true_iff.mp parts.2
  have fits : peakAt g chosen j ≤ cap :=
    Nat.le_trans (of_decide_eq_true rules.2) raised
  apply List.mem_filter.mpr
  refine ⟨parts.1, Bool.and_eq_true_iff.mpr ⟨?_, ?_⟩⟩
  · exact rules.1
  · exact decide_eq_true fits

theorem feasibilityMonotone (g : Graph) (cap n : Nat) (chosen plan : List Nat)
    (raised : g.capacity ≤ cap) (h : certificate g n chosen plan = true) :
    certificate {g with capacity := cap} n chosen plan = true := by
  induction n generalizing chosen plan with
  | zero => cases plan <;> exact h
  | succ n ih =>
    cases plan with
    | nil => exact h
    | cons j tail =>
      have h' := Bool.and_eq_true_iff.mp h
      have member := List.contains_iff_mem.mp h'.1
      exact Bool.and_eq_true_iff.mpr
        ⟨List.contains_iff_mem.mpr (choicePersists g chosen j cap raised member),
          ih (j::chosen) tail h'.2⟩

def greedy (g : Graph) : Nat → List Nat → Option (List Nat)
  | 0, chosen => if chosen.length = g.outputs.length then some [] else none
  | n+1, chosen => do
    let j ← (choices g chosen).head?
    let tail ← greedy g n (j::chosen)
    some (j::tail)

def trap : Graph := ⟨8,[4,4,1,1],[0,0,1,2]⟩
def tight : Graph := {trap with capacity := 5}
def impossible : Graph := {trap with capacity := 4}
def shared : Graph := ⟨4,[2,1,1],[0,1,1]⟩

theorem witnessFits : certificate trap 4 [] [0,2,1,3] = true := by decide
theorem greedyCanMiss : greedy trap 4 [] = none := by decide
theorem lowerCapGuides : greedy tight 4 [] = some [0,2,1,3] := by decide
theorem tooSmall : search impossible 4 [] = [] := by decide
theorem sharedInputRemains : live shared [1,0] = 2 ∧ live shared [2,1,0] = 0 := by decide

#print axioms exactSearch
#print axioms firstSound
#print axioms capacityGuard
#print axioms choicePersists
#print axioms feasibilityMonotone
#print axioms witnessFits
#print axioms greedyCanMiss
#print axioms lowerCapGuides
#print axioms tooSmall
#print axioms sharedInputRemains
end TensorPlans
