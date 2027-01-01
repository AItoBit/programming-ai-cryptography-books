import Lean.Elab.Tactic.Omega

namespace ColumnStore

structure Row where
  key : Nat
  value : Nat
  payload : List Nat

abbrev ColumnPair := List (Nat × Nat)

def project (xs : List Row) : ColumnPair := xs.map (fun x => (x.key,x.value))

def contributes (cutoff : Nat) (bucket : Option Nat) (key value : Nat) : Nat :=
  if key < cutoff ∧ (bucket = none ∨ bucket = some (key % 8)) then value else 0

def rowSum (cutoff : Nat) (bucket : Option Nat) : List Row → Nat
  | [] => 0
  | x::xs => contributes cutoff bucket x.key x.value + rowSum cutoff bucket xs

def columnSum (cutoff : Nat) (bucket : Option Nat) : ColumnPair → Nat
  | [] => 0
  | (k,v)::xs => contributes cutoff bucket k v + columnSum cutoff bucket xs

theorem projectingPreserves (xs : List Row) (cutoff : Nat) (b : Option Nat) :
    columnSum cutoff b (project xs) = rowSum cutoff b xs := by
  induction xs with
  | nil => rfl
  | cons x tail ih => simp [project,columnSum,rowSum,← ih]

theorem rowSumAppend (xs ys : List Row) (cutoff : Nat) (bucket : Option Nat) :
    rowSum cutoff bucket (xs ++ ys) = rowSum cutoff bucket xs + rowSum cutoff bucket ys := by
  induction xs with
  | nil => simp [rowSum]
  | cons x tail ih => simp [rowSum,ih,Nat.add_assoc]

theorem emptyPredicate (xs : List Row) (bucket : Option Nat) : rowSum 0 bucket xs = 0 := by
  induction xs with
  | nil => rfl
  | cons x tail ih => simp [rowSum,contributes,ih]

def tiny : List Row := [⟨0,7,[4]⟩,⟨8,11,[5]⟩,⟨9,3,[1]⟩,⟨49,20,[3]⟩]

theorem groupedExercise : rowSum 49 none tiny = 21 ∧
    rowSum 49 (some 0) tiny = 18 ∧ rowSum 49 (some 1) tiny = 3 := by decide

theorem strictPredicateExercise : rowSum 49 (some 1) [⟨49,20,[]⟩] = 0 := by decide

#print axioms projectingPreserves
#print axioms rowSumAppend
#print axioms emptyPredicate
#print axioms groupedExercise
#print axioms strictPredicateExercise
end ColumnStore
