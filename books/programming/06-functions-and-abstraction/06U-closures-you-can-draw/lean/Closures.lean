import Lean.Elab.Tactic.Omega

namespace Closures

inductive Name where
  | count | bonus
  deriving DecidableEq

abbrev Address := Nat
abbrev Frame := List (Name × Address)
abbrev Env := List Frame

def localBinding : Frame → Name → Option Address
  | [], _ => none
  | (key,addr)::tail, name => if name=key then some addr else localBinding tail name

def lookup : Env → Name → Option Address
  | [], _ => none
  | frame::outer, name => (localBinding frame name).orElse (fun _ => lookup outer name)

theorem nearest (name : Name) (addr : Address) (others : Frame) (outer : Env) :
    lookup (((name,addr)::others)::outer) name = some addr := by simp [lookup,localBinding,Option.orElse]

theorem parentFallback (name : Name) (frame : Frame) (outer : Env)
    (missing : localBinding frame name = none) :
    lookup (frame::outer) name = lookup outer name := by simp [lookup,missing,Option.orElse]

abbrev Store := Address → Int

def increment (store : Store) (slot : Address) (delta : Int) : Store :=
  fun i => if i=slot then store i+delta else store i

theorem ownCell (store : Store) (addr : Address) (delta : Int) :
    increment store addr delta addr = store addr+delta := by simp [increment]

theorem otherCell (store : Store) (addr other : Address) (delta : Int) (separate : other ≠ addr) :
    increment store addr delta other = store other := by simp [increment,separate]

def run (env : Env) (store : Store) (delta : Int) : Option (Int × Store) := do
  let slot ← lookup env .count
  let bonus ← lookup env .bonus
  let updated := increment store slot delta
  pure (updated slot + updated bonus, updated)

def root : Env := [[(.count,0),(.bonus,1)]]
def counterA : Env := [(.count,2)] :: root
def counterB : Env := [(.count,3)] :: root
def childA : Env := [(.bonus,4)] :: counterA
def childB : Env := [(.bonus,5)] :: counterB

def start : Store
  | 0 => 1000000
  | 2 => 0
  | 3 => 100
  | 4 => 10
  | 5 => 20
  | _ => 0

def result (env : Env) (store : Store) (delta : Int) : Option Int :=
  (run env store delta).map Prod.fst

theorem nestedExercise :
    lookup childA .count = some 2 ∧ lookup childA .bonus = some 4 ∧
    result childA start 3 = some 13 := by decide

theorem shadowExercise :
    lookup counterA .count = some 2 ∧ lookup counterB .count = some 3 ∧
    result counterA start 1 = some 1 := by decide

theorem sharedExercise :
    let after := increment start 2 3
    result counterA after 0 = some 3 ∧ result childA after 0 = some 13 ∧
    result counterB after 0 = some 100 := by decide

structure Closure where
  captured : Env

def applyClosure (fn : Closure) (_caller : Env) (store : Store) (delta : Int) :=
  run fn.captured store delta

theorem callerIndependent (fn : Closure) (left right : Env) (store : Store) (delta : Int) :
    applyClosure fn left store delta = applyClosure fn right store delta := rfl

#print axioms callerIndependent
#print axioms nearest
#print axioms parentFallback
#print axioms ownCell
#print axioms otherCell
#print axioms nestedExercise
#print axioms shadowExercise
#print axioms sharedExercise
end Closures
