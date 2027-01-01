import Lean.Elab.Tactic.Omega

namespace Interfaces
inductive Phase where
  | ready | opened | closed
  deriving DecidableEq, Repr
inductive Request where
  | connect | send (amount : Nat) | finish
  deriving DecidableEq, Repr

structure Client (p : Phase) where
  total : Nat

def initial : Client .ready := ⟨0⟩
def connect (x : Client .ready) : Client .opened := ⟨x.total⟩
def send (x : Client .opened) (n : Nat) : Client .opened := ⟨x.total+n⟩
def finish (x : Client .opened) : Client .closed := ⟨x.total⟩

abbrev State := Phase × Nat
def weak : State → Request → Option State
  | (.ready,n), .connect => some (.opened,n)
  | (.opened,n), .send k => some (.opened,n+k)
  | (.opened,n), .finish => some (.closed,n)
  | _, _ => none

inductive Legal : Phase → Request → Phase → Prop
  | connect : Legal .ready .connect .opened
  | send : Legal .opened (.send n) .opened
  | finish : Legal .opened .finish .closed

theorem runtimeMatches (p q : Phase) (req : Request) (total : Nat) :
    (∃ n, weak (p,total) req = some (q,n)) ↔ Legal p req q := by
  constructor
  · intro ⟨n,h⟩
    cases p <;> cases req <;> cases q <;> simp [weak] at h
    all_goals constructor
  · intro h
    cases h <;> exact ⟨_,rfl⟩

def erase (x : Client p) : State := (p,x.total)

theorem connectErases (x : Client .ready) :
    weak (erase x) .connect = some (erase (connect x)) := rfl

theorem sendErases (x : Client .opened) (n : Nat) :
    weak (erase x) (.send n) = some (erase (send x n)) := rfl

theorem finishErases (x : Client .opened) :
    weak (erase x) .finish = some (erase (finish x)) := rfl

def replay : State → List Request → Option State
  | s, [] => some s
  | s, x::xs => (weak s x).bind (fun after => replay after xs)

theorem goodTrace : replay (.ready,0) [.connect,.send 2,.send 5,.finish] = some (.closed,7) ∧
    replay (.ready,0) [.connect,.finish] = some (.closed,0) := by decide

theorem badTraces :
    replay (.ready,0) [.send 1] = none ∧
    replay (.ready,0) [.connect,.finish,.finish] = none ∧
    replay (.ready,0) [.connect,.connect] = none := by decide

theorem sendTwice (s : Client .opened) (a b : Nat) :
    (send (send s a) b).total = (send s (a+b)).total := by simp [send,Nat.add_assoc]

#print axioms runtimeMatches
#print axioms connectErases
#print axioms sendErases
#print axioms finishErases
#print axioms goodTrace
#print axioms badTraces
#print axioms sendTwice
end Interfaces
