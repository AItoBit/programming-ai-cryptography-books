import Std
namespace Incremental

structure Node where
  source : Nat
  deps : List Nat

structure Key where
  source : Nat
  inputs : List Nat
  deriving DecidableEq

structure Entry where
  key : Key
  value : Nat

def signature (node : Node) (built : List Nat) : Key :=
  ⟨node.source, node.deps.map (fun i => (built[i]?).getD 0)⟩

def evaluate (key : Key) : Nat := key.source + key.inputs.sum

def trusted (entries : List Entry) : Prop :=
  ∀ e ∈ entries, e.value = evaluate e.key

def choose (entries : List Entry) (key : Key) : Nat :=
  match entries with
  | [] => evaluate key
  | e :: _ => if e.key = key then e.value else evaluate key

theorem choose_sound (entries : List Entry) (k : Key) (h : trusted entries) :
    choose entries k = evaluate k := by
  cases entries with
  | nil => rfl
  | cons e rest =>
    by_cases same : e.key = k
    · have value := h e (by simp)
      simpa [choose, same] using value.trans (congrArg evaluate same)
    · simp [choose, same]

theorem trusted_tail (entries : List Entry) (h : trusted entries) :
    trusted entries.tail := by
  intro e he
  cases entries with
  | nil => simp at he
  | cons first rest => exact h e (List.mem_cons.mpr (Or.inr he))

def fresh : List Node → List Nat → List Nat
  | [], built => built
  | n :: ns, built => fresh ns (built ++ [evaluate (signature n built)])

def reuse : List Node → List Entry → List Nat → List Nat
  | [], _, built => built
  | n :: ns, cache, built => reuse ns cache.tail (built ++ [choose cache (signature n built)])

theorem reuse_agrees (nodes : List Node) (entries : List Entry) (built : List Nat)
    (h : trusted entries) : reuse nodes entries built = fresh nodes built := by
  induction nodes generalizing entries built with
  | nil => rfl
  | cons n rest ih =>
    simp only [reuse, fresh, choose_sound _ _ h]
    exact ih entries.tail _ (trusted_tail entries h)

inductive Path : Nat → Nat → Prop
  | edge {a b} : a < b → Path a b
  | join {a b c} : Path a b → Path b c → Path a c

theorem increasing_path {a b : Nat} (p : Path a b) : a < b := by
  induction p with
  | edge h => exact h
  | join _ _ h1 h2 => exact Nat.lt_trans h1 h2

theorem no_cycle (i : Nat) (p : Path i i) : False :=
  Nat.lt_irrefl i (increasing_path p)

def fixtureGraph (a : Nat) : List Node :=
  [⟨a,[]⟩, ⟨4,[]⟩, ⟨5,[0]⟩, ⟨6,[1]⟩, ⟨1,[2,3]⟩, ⟨7,[]⟩]

theorem base_outputs : fresh (fixtureGraph 2) [] = [2,4,7,10,18,7] := by decide
theorem edit_outputs : fresh (fixtureGraph 3) [] = [3,4,8,10,19,7] := by decide

theorem incomplete_key_counterexample :
    (⟨5,[2]⟩ : Key).source = (⟨5,[3]⟩ : Key).source ∧
    evaluate ⟨5,[2]⟩ ≠ evaluate ⟨5,[3]⟩ := by decide

def keys : List Node → List Nat → List Key
  | [], _ => []
  | n :: ns, built =>
    let k := signature n built
    k :: keys ns (built ++ [evaluate k])

def changed : List Key → List Key → Nat → List Nat
  | k :: ks, l :: ls, i =>
    if k = l then changed ks ls (i + 1) else i :: changed ks ls (i + 1)
  | _, _, _ => []

theorem edited_set :
    changed (keys (fixtureGraph 2) []) (keys (fixtureGraph 3) []) 0 = [0,2,4] := by decide

#print axioms edited_set
#print axioms choose_sound
#print axioms trusted_tail
#print axioms reuse_agrees
#print axioms increasing_path
#print axioms no_cycle
#print axioms base_outputs
#print axioms edit_outputs
#print axioms incomplete_key_counterexample
end Incremental
