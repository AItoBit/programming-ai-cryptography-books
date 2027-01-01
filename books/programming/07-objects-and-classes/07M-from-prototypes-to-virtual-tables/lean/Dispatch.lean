namespace DispatchStudy

def lookup {Key Method : Type} [DecidableEq Key] (key : Key) :
    List (Key → Option Method) → Option Method
  | [] => none
  | table :: parents =>
    match table key with
    | some method => some method
    | none => lookup key parents

def replace {Key Method : Type} [DecidableEq Key] (table : Key → Option Method)
    (key : Key) (method : Method) : Key → Option Method :=
  fun other => if other = key then some method else table other

theorem firstDefinition {Key Method : Type} [DecidableEq Key]
    (key : Key) (table : Key → Option Method) (parents : List (Key → Option Method))
    (method : Method) (present : table key = some method) :
    lookup key (table :: parents) = some method := by simp [lookup, present]

theorem inheritMissing {Key Method : Type} [DecidableEq Key]
    (key : Key) (table : Key → Option Method) (parents : List (Key → Option Method))
    (absent : table key = none) : lookup key (table :: parents) = lookup key parents := by
  simp [lookup, absent]

theorem replacementShadows {Key Method : Type} [DecidableEq Key]
    (table : Key → Option Method) (key : Key) (method : Method)
    (parents : List (Key → Option Method)) :
    lookup key (replace table key method :: parents) = some method := by
  simp [replace, lookup]

theorem unrelatedSelector {Key Method : Type} [DecidableEq Key]
    (table : Key → Option Method) (key other : Key) (method : Method)
    (different : other ≠ key) (parents : List (Key → Option Method)) :
    lookup other (replace table key method :: parents) = lookup other (table :: parents) := by
  simp [replace, different, lookup]

inductive Selector where | adjust | cost | unknown
  deriving DecidableEq, Repr
inductive Method where | baseAdjust | childAdjust | baseCost | childCost | replacement
  deriving DecidableEq, Repr

def baseTable : Selector → Option Method
  | .adjust => some .baseAdjust
  | .cost => some .baseCost
  | .unknown => none

def childTable : Selector → Option Method
  | .adjust => some .childAdjust
  | .cost => some .childCost
  | .unknown => none

def baseChain := [baseTable]
def childChain := [childTable, baseTable]
def leafChain := [(fun _ => none), childTable, baseTable]
def siblingChain := [(fun _ => none), baseTable]

def adjust (actual : List (Selector → Option Method)) (x : Nat) : Nat :=
  match lookup .adjust actual with
  | some .childAdjust => 2 * x
  | _ => x

def sendCost (lookupStart actual : List (Selector → Option Method)) (x : Nat) :
    Option (Method × Nat) :=
  match lookup .cost lookupStart with
  | some .baseCost => some (.baseCost, adjust actual x + 1)
  | some .childCost => some (.childCost, adjust actual x + 10)
  | some .replacement => some (.replacement, adjust actual x + 100)
  | _ => none

theorem exerciseOwners :
    sendCost baseChain baseChain 3 = some (.baseCost, 4) ∧
    sendCost childChain childChain 3 = some (.childCost, 16) ∧
    sendCost leafChain leafChain 3 = some (.childCost, 16) ∧
    sendCost siblingChain siblingChain 3 = some (.baseCost, 4) := by decide

theorem exerciseParent (x : Nat) :
    sendCost baseChain leafChain x = some (.baseCost, 2*x+1) := by rfl

theorem exerciseMissing : lookup .unknown leafChain = none := by decide

def patchedChain := [(fun _ => none), replace childTable Selector.cost Method.replacement, baseTable]

theorem exerciseReplacement (x : Nat) :
    sendCost patchedChain patchedChain x = some (.replacement, 2*x+100) ∧
    sendCost baseChain baseChain x = some (.baseCost, x+1) := by exact ⟨rfl, rfl⟩

#print axioms firstDefinition
#print axioms inheritMissing
#print axioms replacementShadows
#print axioms unrelatedSelector
#print axioms exerciseOwners
#print axioms exerciseParent
#print axioms exerciseMissing
#print axioms exerciseReplacement
end DispatchStudy
