import Init.Data.List.Sort.Lemmas
import Lean.Elab.Tactic.Omega

namespace Shapes

inductive Dim where
  | lit (n : Nat)
  | sym (id : Nat)
  deriving DecidableEq, Repr

def value (env : Nat → Nat) : Dim → Nat
  | .lit n => n
  | .sym id => env id

def concrete (x y : Nat) : Option Nat :=
  if x = y ∨ y = 1 then some x else if x = 1 then some y else none

def axis (x y : Dim) : Option Dim :=
  if x = y ∨ y = .lit 1 then some x else if x = .lit 1 then some y else none

theorem axisSound (env : Nat → Nat) (x y z : Dim) (h : axis x y = some z) :
    concrete (value env x) (value env y) = some (value env z) := by
  by_cases eq : x = y
  · subst y
    simp [axis] at h
    subst z
    simp [concrete]
  · by_cases one : y = .lit 1
    · subst y
      simp [axis] at h
      subst z
      simp [concrete,value]
    · by_cases leftOne : x = .lit 1
      · subst x
        simp [axis,eq,one] at h
        subst z
        change concrete 1 (value env y) = some (value env y)
        by_cases rightValue : value env y = 1
        · simp [concrete,rightValue]
        · have other : 1 ≠ value env y := Ne.symm rightValue
          simp [concrete,rightValue,other]
      · simp [axis,eq,one,leftOne] at h

def align (combine : α → α → Option α) : List α → List α → Option (List α)
  | [], right => some right
  | left, [] => some left
  | x::xs, y::ys =>
    match combine x y, align combine xs ys with
    | some z, some rest => some (z::rest)
    | _,_ => none

theorem alignSound (env : Nat → Nat) (left right result : List Dim)
    (h : align axis left right = some result) :
    align concrete (left.map (value env)) (right.map (value env)) = some (result.map (value env)) := by
  induction left generalizing right result with
  | nil =>
    simp [align] at h
    subst result
    simp [align]
  | cons x xs ih =>
    cases right with
    | nil =>
      simp [align] at h
      subst result
      simp [align]
    | cons y ys =>
      cases a : axis x y <;> cases rest : align axis xs ys <;> simp [align,a,rest] at h
      subst result
      simp [align,axisSound _ _ _ _ a,ih _ _ rest]

def broadcast (left right : List Dim) : Option (List Dim) :=
  (align axis left.reverse right.reverse).map List.reverse

def runtimeBroadcast (left right : List Nat) : Option (List Nat) :=
  (align concrete left.reverse right.reverse).map List.reverse

theorem broadcastSound (env : Nat → Nat) (left right result : List Dim)
    (h : broadcast left right = some result) :
    runtimeBroadcast (left.map (value env)) (right.map (value env)) = some (result.map (value env)) := by
  obtain ⟨rev, steps, resultEq⟩ := Option.map_eq_some'.mp h
  subst result
  unfold runtimeBroadcast
  rw [← List.map_reverse, ← List.map_reverse, alignSound _ _ _ _ steps]
  simp [List.map_reverse]

def coefficient : List Dim → Nat
  | [] => 1
  | .lit n::tail => n * coefficient tail
  | .sym _::tail => coefficient tail

def variables : List Dim → List Nat
  | [] => []
  | .lit _::tail => variables tail
  | .sym i::tail => i :: variables tail

def product (ns : List Nat) : Nat := ns.foldr (· * ·) 1
def volume (env : Nat → Nat) (shape : List Dim) : Nat := product (shape.map (value env))

theorem volumeFactor (env : Nat → Nat) (shape : List Dim) :
    volume env shape = coefficient shape * product ((variables shape).map env) := by
  induction shape with
  | nil => rfl
  | cons d ds ih =>
    cases d <;> simp [volume,product,value,coefficient,variables] at *
    · rw [ih]; simp [Nat.mul_assoc]
    · rw [ih]; simp [Nat.mul_left_comm]

theorem permKeepsProduct (p : List.Perm xs ys) : product xs = product ys := by
  induction p with
  | nil => rfl
  | cons _ _ ih => simp [product] at *; rw [ih]
  | swap => simp [product,Nat.mul_left_comm]
  | trans _ _ first second => exact first.trans second

def normal (shape : List Dim) : Nat × List Nat :=
  if coefficient shape = 0 then (0,[]) else (coefficient shape,(variables shape).mergeSort)

theorem volumeNormal (env : Nat → Nat) (shape : List Dim) :
    volume env shape = (normal shape).1 * product ((normal shape).2.map env) := by
  rw [volumeFactor]
  by_cases z : coefficient shape = 0
  · simp [normal,z]
  · have perm := (List.mergeSort_perm (variables shape) (· ≤ ·)).map env
    simp [normal,z,permKeepsProduct perm]

def reshapeSupported (left right : List Dim) : Bool := decide (normal left = normal right)

theorem reshapeSound (env : Nat → Nat) (left right : List Dim)
    (h : reshapeSupported left right = true) : volume env left = volume env right := by
  have eq : normal left = normal right := of_decide_eq_true h
  rw [volumeNormal env left, volumeNormal env right, eq]

theorem rankExercise :
    broadcast [.sym 0,.lit 1,.lit 3] [.lit 2,.lit 3] = some [.sym 0,.lit 2,.lit 3] ∧
    broadcast [.lit 0] [.lit 1] = some [.lit 0] := by decide

theorem guardedExercise :
    broadcast [.sym 0] [.sym 1] = none ∧
    runtimeBroadcast [2] [2] = some [2] := by decide

theorem factorExercise :
    reshapeSupported [.lit 2,.sym 0,.lit 3,.sym 1] [.sym 1,.lit 6,.sym 0] = true ∧
    reshapeSupported [.sym 0,.sym 0] [.sym 0] = false := by
  simp [reshapeSupported,normal,coefficient,variables,List.mergeSort,List.merge]

theorem zeroExercise :
    reshapeSupported [.lit 0,.sym 0] [.sym 1,.lit 0,.sym 1] = true := by decide

def broadcastIndex (source outputIndex : Nat) : Nat :=
  if source = 1 then 0 else outputIndex

theorem indexSound (x y output index : Nat) (shape : concrete x y = some output)
    (inRange : index < output) :
    broadcastIndex x index < x ∧ broadcastIndex y index < y := by
  unfold concrete at shape
  by_cases a : x = y ∨ y = 1
  · simp [a] at shape
    subst output
    rcases a with same | unit
    · subst y
      by_cases u : x = 1 <;> simp [broadcastIndex,u,inRange]
    · subst y
      by_cases u : x = 1 <;> simp [broadcastIndex,u,inRange]
  · by_cases unit : x = 1
    · simp only [if_neg a, if_pos unit, Option.some.injEq] at shape
      subst output
      subst x
      by_cases u : y = 1 <;> simp [broadcastIndex,u,inRange]
    · simp [a,unit] at shape

def reshapeSlot {old new : Nat} (count : old = new) (atIndex : Fin new) : Fin old :=
  ⟨atIndex.val, by omega⟩

theorem rowMajorSlot {old new : Nat} (count : old = new) (atIndex : Fin new) :
    (reshapeSlot count atIndex).val = atIndex.val := rfl

#print axioms indexSound
#print axioms rowMajorSlot
#print axioms axisSound
#print axioms alignSound
#print axioms broadcastSound
#print axioms volumeFactor
#print axioms permKeepsProduct
#print axioms volumeNormal
#print axioms reshapeSound
#print axioms rankExercise
#print axioms guardedExercise
#print axioms factorExercise
#print axioms zeroExercise

end Shapes

