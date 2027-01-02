import Std

namespace InventoryViews

inductive Component
  | goUsed | goExtra | goGenerated | rustCore | rustExtra | pyBase | pyExtra | pyRendered
  deriving DecidableEq

def project (selected : Component → Bool) (candidates : List Component) : List Component :=
  candidates.filter selected

def disagreement (left right : Component → Bool) (id : Component) : Bool :=
  !(left id == right id)

theorem absent_difference (left right : Component → Bool) (id : Component)
    (h : left id = right id) : disagreement left right id = false := by
  simp [disagreement, h]

theorem same_observation_repeats (left right : Component → Bool)
    (h : ∀ id, left id = right id) (candidates : List Component) :
    project left candidates = project right candidates := by
  have equal : left = right := funext h
  rw [equal]

def goDefault : Component → Bool
  | .goUsed | .goGenerated => true
  | _ => false
def goEnabled : Component → Bool
  | .goUsed | .goGenerated | .goExtra => true
  | _ => false

def rustDefault : Component → Bool
  | .rustCore => true
  | _ => false
def rustEnabled : Component → Bool
  | .rustCore | .rustExtra => true
  | _ => false

def pythonDeclared : Component → Bool
  | .pyBase | .pyExtra => true
  | _ => false
def pythonOnDisk : Component → Bool
  | .pyBase | .pyRendered => true
  | _ => false

theorem exercise_go :
    disagreement goDefault goEnabled .goExtra = true ∧
    disagreement goDefault goEnabled .goGenerated = false := by decide
theorem exercise_rust :
    disagreement rustDefault rustEnabled .rustExtra = true ∧
    disagreement rustDefault rustEnabled .rustCore = false := by decide
theorem exercise_python :
    disagreement pythonDeclared pythonOnDisk .pyExtra = true ∧
    disagreement pythonDeclared pythonOnDisk .pyRendered = true := by decide

#print axioms absent_difference
#print axioms same_observation_repeats
#print axioms exercise_go
#print axioms exercise_rust
#print axioms exercise_python
end InventoryViews
