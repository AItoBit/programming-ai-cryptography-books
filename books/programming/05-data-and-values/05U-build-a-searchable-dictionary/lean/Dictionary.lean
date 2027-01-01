import Init.Data.List.Lemmas
import Lean.Elab.Tactic.Omega

namespace Dictionary

inductive Trie where
  | empty
  | node (terminal : Bool) (low high : Trie)

def view : Trie → Bool × Trie × Trie
  | .empty => (false,.empty,.empty)
  | .node terminal low high => (terminal,low,high)

def has : List Bool → Trie → Bool
  | [], t => (view t).1
  | false::key, t => has key (view t).2.1
  | true::key, t => has key (view t).2.2

def insert : List Bool → Trie → Trie
  | [], t => .node true (view t).2.1 (view t).2.2
  | false::key, t => .node (view t).1 (insert key (view t).2.1) (view t).2.2
  | true::key, t => .node (view t).1 (view t).2.1 (insert key (view t).2.2)

theorem lookupInsert (word query : List Bool) (t : Trie) :
    has query (insert word t) = (decide (query = word) || has query t) := by
  induction word generalizing query t with
  | nil =>
    cases query with
    | nil => simp [insert,has,view]
    | cons x tail => cases x <;> simp [insert,has,view]
  | cons b w ih =>
    cases query with
    | nil => cases b <;> simp [insert,has,view]
    | cons c q =>
      cases b <;> cases c <;> simp [insert,has,view,ih]

def fromWords (words : List (List Bool)) : Trie :=
  words.foldr insert .empty

theorem emptyMiss (key : List Bool) : has key .empty = false := by
  induction key with
  | nil => rfl
  | cons b k ih => cases b <;> simpa [has,view] using ih

theorem lookupModel (words : List (List Bool)) (key : List Bool) :
    has key (fromWords words) = true ↔ key ∈ words := by
  induction words with
  | nil => simp [fromWords,emptyMiss]
  | cons w ws ih =>
    change has key (insert w (fromWords ws)) = true ↔ key ∈ w::ws
    simp [lookupInsert,ih]

def subtree : List Bool → Trie → Trie
  | [], t => t
  | false::key, t => subtree key (view t).2.1
  | true::key, t => subtree key (view t).2.2

theorem prefixSound (stem suffix : List Bool) (t : Trie) :
    has suffix (subtree stem t) = has (stem++suffix) t := by
  induction stem generalizing t with
  | nil => rfl
  | cons b tail ih => cases b <;> simp [subtree,has,ih]

def sortedWindow (lo hi : Nat) (n : Nat) := lo ≤ n ∧ n < hi
theorem windowPartition (lo hi n : Nat) :
    n < lo ∨ sortedWindow lo hi n ∨ hi ≤ n := by
  unfold sortedWindow
  omega

def lab : Trie := fromWords [[false],[false,true],[true,false]]
theorem terminalExercise : has [false] lab = true ∧ has [true] lab = false := by decide
theorem prefixExercise :
    has [] (subtree [false] lab) = true ∧
    has [true] (subtree [false] lab) = true ∧
    has [false] (subtree [false] lab) = false := by decide
theorem rangeExercise :
    sortedWindow 2 4 2 ∧ sortedWindow 2 4 3 ∧ ¬ sortedWindow 2 4 4 := by
  simp [sortedWindow]

#print axioms lookupInsert
#print axioms emptyMiss
#print axioms lookupModel
#print axioms prefixSound
#print axioms windowPartition
#print axioms terminalExercise
#print axioms prefixExercise
#print axioms rangeExercise
end Dictionary
