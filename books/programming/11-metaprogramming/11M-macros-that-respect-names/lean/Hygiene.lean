namespace Pipeline
abbrev Environment := Nat → Nat

def bind (env : Environment) (name value : Nat) : Environment :=
  fun key => if key = name then value else env key

theorem binderVisible (env : Environment) (name value : Nat) :
    bind env name value name = value := by simp [bind]

theorem unrelatedRead (env : Environment) (tmp value key : Nat) (fresh : key ≠ tmp) :
    bind env tmp value key = env key := by simp [bind,fresh]

theorem stageRead (env : Environment) (name tmp input key : Nat) (fresh : key ≠ tmp) :
    bind (bind env tmp input) name input key = bind env name input key := by
  by_cases h : key=name <;> simp [bind,h,fresh]

def base (key : Nat) := if key=0 then 100 else 700

theorem exerciseCollision :
    2 + bind (bind base 2 2) 1 2 0 = 102 ∧
    2 + bind (bind base 0 2) 1 2 0 = 4 := by decide

theorem exerciseLaterStage :
    (2 * (3 + 100) + 700 : Nat) = 906 := by decide

theorem exerciseNoStages : (List.foldl (· + ·) 7 ([] : List Nat)) = 7 := rfl

#print axioms binderVisible
#print axioms unrelatedRead
#print axioms stageRead
#print axioms exerciseCollision
#print axioms exerciseLaterStage
#print axioms exerciseNoStages
end Pipeline
