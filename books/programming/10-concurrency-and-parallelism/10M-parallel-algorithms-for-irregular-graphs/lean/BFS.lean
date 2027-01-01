namespace Frontier
abbrev Graph := Nat → List Nat

def Reach (adj : Graph) (source : Nat) : Nat → Nat → Prop
  | 0, v => v = source
  | layer+1, v =>
    Reach adj source layer v ∨
    ∃ previous, Reach adj source layer previous ∧ v ∈ adj previous

theorem reachMono (adj : Graph) (source v small large : Nat) (le : small ≤ large)
    (observed : Reach adj source small v) : Reach adj source large v := by
  induction large generalizing small with
  | zero =>
    have same : small = 0 := by omega
    simpa [same] using observed
  | succ layer ih =>
    by_cases same : small = layer + 1
    · simpa [same] using observed
    · have less : small ≤ layer := by omega
      exact Or.inl (ih small less observed)

def FirstDepth (adj : Graph) (source candidate layer : Nat) : Prop :=
  Reach adj source layer candidate ∧
    ∀ earlier, earlier < layer → ¬ Reach adj source earlier candidate

theorem newNeighbor (adj : Graph) (source predecessor candidate layer : Nat)
    (near : Reach adj source layer predecessor) (edge : candidate ∈ adj predecessor)
    (unvisited : ¬ Reach adj source layer candidate) :
    FirstDepth adj source candidate (layer+1) := by
  constructor
  · exact Or.inr ⟨predecessor,near,edge⟩
  · intro earlier smaller path
    exact unvisited (reachMono adj source candidate earlier layer (by omega) path)

def claim (depth : Nat) (old : Option Nat) : Option Nat × Bool :=
  match old with
  | none => (some depth,true)
  | some value => (some value,false)

theorem oneClaim (first second : Nat) :
    claim second (claim first none).1 = (some first,false) := rfl

theorem splitNoLoss (positions : List Nat) (cut : Nat) :
    positions.take cut ++ positions.drop cut = positions := List.take_append_drop cut positions

theorem exerciseStar :
    32768 / 4 = 8192 ∧ 8192 * 4 = 32768 := by decide

theorem exerciseTrailingEmpty :
    ([0,1] : List Nat).take 4 ++ ([0,1] : List Nat).drop 4 = [0,1] := by decide

theorem exerciseClaimRace :
    claim 3 (claim 3 none).1 = (some 3,false) := oneClaim 3 3

#print axioms reachMono
#print axioms newNeighbor
#print axioms oneClaim
#print axioms splitNoLoss
#print axioms exerciseStar
#print axioms exerciseTrailingEmpty
#print axioms exerciseClaimRace
end Frontier
