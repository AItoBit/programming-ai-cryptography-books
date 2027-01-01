import Init
import Lean.Elab.Tactic.Omega
namespace HandlerOrder

inductive Op where
  | bump (amount : Int)
  | cancel
  deriving DecidableEq

def summary : List Op → Bool × Int
  | [] => (false,0)
  | .cancel :: _ => (true,0)
  | .bump d :: tail => let (aborted, delta) := summary tail; (aborted,d+delta)

def preserve (state : Int) : List Op → Bool × Int
  | [] => (false,state)
  | .cancel :: _ => (true,state)
  | .bump d :: tail => preserve (state+d) tail

def discard (state : Int) : List Op → Option Int
  | [] => some state
  | .cancel :: _ => none
  | .bump d :: tail => discard (state+d) tail

def observeRollback (state : Int) (program : List Op) : Bool × Int :=
  match discard state program with
  | none => (true,state)
  | some final => (false,final)

theorem prefixPreserve (s : Int) (p : List Op) :
    preserve s p = ((summary p).1,s+(summary p).2) := by
  induction p generalizing s with
  | nil => simp [preserve, summary]
  | cons op tail ih =>
    cases op with
    | cancel => simp [preserve, summary]
    | bump d =>
      have aux := ih (s+d)
      cases hs : summary tail with
      | mk flag delta => simp [preserve, summary, hs, aux, Int.add_assoc]

theorem prefixDiscard (s : Int) (p : List Op) :
    discard s p = if (summary p).1 then none else some (s+(summary p).2) := by
  induction p generalizing s with
  | nil => simp [discard, summary]
  | cons op tail ih =>
    cases op with
    | cancel => simp [discard, summary]
    | bump d =>
      have aux := ih (s+d)
      cases hs : summary tail with
      | mk flag delta => simp [discard, summary, hs, aux, Int.add_assoc]

theorem agreeIff (s : Int) (p : List Op) : preserve s p = observeRollback s p ↔
    (summary p).1 = false ∨ (summary p).2 = 0 := by
  rw [prefixPreserve]
  unfold observeRollback
  rw [prefixDiscard]
  cases hp : summary p with
  | mk flag delta =>
    cases flag
    · simp
    · simp only [Prod.fst, Prod.snd, Bool.true_eq_false, false_or, ite_true, Prod.mk.injEq, true_and]
      omega

theorem cancelSuffix (s : Int) (suffix : List Op) :
    preserve s (.cancel :: suffix) = (true,s) ∧
      observeRollback s (.cancel :: suffix) = (true,s) := by
  simp [preserve, observeRollback, discard]

theorem singleInstructionAgrees (s : Int) (op : Op) :
    preserve s [op] = observeRollback s [op] := by
  cases op <;> rfl

theorem shorterAgrees (s : Int) (p : List Op) (h : p.length < 2) :
    preserve s p = observeRollback s p := by
  cases p with
  | nil => rfl
  | cons o rest =>
    cases rest with
    | nil => exact singleInstructionAgrees s o
    | cons a b => simp at h; omega

theorem shortestWitness (s : Int) :
    preserve s [.bump 1,.cancel] ≠ observeRollback s [.bump 1,.cancel] := by
  intro h
  have e := congrArg Prod.snd h
  change s + 1 = s at e
  omega

theorem balancedPrefix (s : Int) :
    preserve s [.bump 1,.bump (-1),.cancel] =
      observeRollback s [.bump 1,.bump (-1),.cancel] := by
  apply (agreeIff s _).mpr
  exact Or.inr (by decide)

#print axioms prefixPreserve
#print axioms prefixDiscard
#print axioms agreeIff
#print axioms cancelSuffix
#print axioms singleInstructionAgrees
#print axioms shorterAgrees
#print axioms shortestWitness
#print axioms balancedPrefix
end HandlerOrder
