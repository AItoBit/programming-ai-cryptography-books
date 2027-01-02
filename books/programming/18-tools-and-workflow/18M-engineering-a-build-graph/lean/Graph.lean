import Std
namespace BuildGraph

inductive Job where | factor | bias | app
  deriving DecidableEq

def classify (factorChanged biasChanged : Bool) : List Job :=
  (if factorChanged then [.factor] else []) ++
  (if biasChanged then [.bias] else []) ++
  (if factorChanged || biasChanged then [.app] else [])

def app (factor bias payload : Nat) : Nat := factor * payload + bias

theorem both_deps_authorize_reuse (a b c d x : Nat) (ha : a = c) (hb : b = d) :
    app a b x = app c d x := by simp [ha, hb]

theorem minimal_factor_change : classify true false = [.factor, .app] := rfl
theorem stable_warm : classify false false = [] := rfl
theorem zero_payload (a b : Nat) : app a b 0 = b := by simp [app]

theorem exercise_outputs :
    app 2 5 4 = 13 ∧ app 3 5 4 = 17 ∧ app 2 5 4 ≠ app 3 5 4 := by decide

theorem both_dirty : classify true true = [.factor, .bias, .app] := rfl

#print axioms both_deps_authorize_reuse
#print axioms minimal_factor_change
#print axioms stable_warm
#print axioms zero_payload
#print axioms exercise_outputs
#print axioms both_dirty
end BuildGraph
