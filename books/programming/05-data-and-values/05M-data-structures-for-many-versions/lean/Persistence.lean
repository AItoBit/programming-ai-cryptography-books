import Lean.Elab.Tactic.Omega

namespace Persistence

inductive Tree where
  | empty
  | leaf (value : Int)
  | branch (l r : Tree)
  deriving Repr, DecidableEq

def sides : Tree → Tree × Tree
  | .branch l r => (l,r)
  | _ => (.empty,.empty)

def get : List Bool → Tree → Option Int
  | [], .leaf v => some v
  | [], _ => none
  | false::q, t => get q (sides t).1
  | true::q, t => get q (sides t).2

def put : List Bool → Int → Tree → Tree
  | [], v, _ => .leaf v
  | false::p, v, t => .branch (put p v (sides t).1) (sides t).2
  | true::p, v, t => .branch (sides t).1 (put p v (sides t).2)

theorem putSame (path : List Bool) (v : Int) (t : Tree) :
    get path (put path v t) = some v := by
  induction path generalizing t with
  | nil => rfl
  | cons b tail ih => cases b <;> simp [put,get,sides,ih]

theorem putOther (path query : List Bool) (v : Int) (t : Tree)
    (height : path.length = query.length) (distinct : path ≠ query) :
    get query (put path v t) = get query t := by
  induction path generalizing query t with
  | nil => cases query <;> simp at height distinct
  | cons b tail ih =>
    cases query with
    | nil => simp at height
    | cons c rest =>
      have len : tail.length = rest.length := by simpa using height
      cases b <;> cases c <;> simp_all [put,get,sides]

def occupied : Tree → Nat
  | .empty => 0
  | _ => 1

def copied : List Bool → Tree → Nat
  | [], t => occupied t
  | false::tail, t => occupied t + copied tail (sides t).1
  | true::tail, t => occupied t + copied tail (sides t).2

theorem copyBound (path : List Bool) (t : Tree) : copied path t ≤ path.length+1 := by
  have maxOccupied (t : Tree) : occupied t ≤ 1 := by cases t <;> simp [occupied]
  induction path generalizing t with
  | nil => exact maxOccupied t
  | cons b tail ih =>
    cases b
    · have sub := ih (sides t).1
      have root := maxOccupied t
      simp only [copied,List.length_cons]
      omega
    · have sub := ih (sides t).2
      have root := maxOccupied t
      simp only [copied,List.length_cons]
      omega

def save (current : Tree) (older : List Tree) (path : List Bool) (v : Int) : List Tree :=
  put path v current :: current :: older

def undo (history : List Tree) : Option (List Tree) :=
  match history with
  | _::old::older => some (old::older)
  | _ => none

theorem undoSaved (current : Tree) (older : List Tree) (path : List Bool) (v : Int) :
    undo (save current older path v) = some (current::older) := rfl

def one := put [false,false] 1 .empty
def two := put [true,false] 2 one

theorem appendExercise : copied [true,false] one = 1 ∧
    get [false,false] two = some 1 ∧ get [true,false] two = some 2 := by decide

theorem editExercise : copied [false,false] two = 3 ∧
    get [false,false] (put [false,false] 17 two) = some 17 ∧
    get [false,false] two = some 1 := by decide

theorem historyExercise :
    undo (save one [] [true,false] 2) = some [one] ∧ undo [one] = none := by decide

#print axioms putSame
#print axioms putOther
#print axioms copyBound
#print axioms undoSaved
#print axioms appendExercise
#print axioms editExercise
#print axioms historyExercise
end Persistence
