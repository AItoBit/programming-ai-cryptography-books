import Init.Data.Option.Lemmas
import Lean.Elab.Tactic.Omega

namespace CounterLang

inductive Cmd where
  | skip | set (n : Nat) | bump (n : Nat)
  | seq (first next : Cmd)
  | ifZero (zero nonzero : Cmd)
  deriving DecidableEq, Repr

def run : Cmd → Nat → Nat
  | .skip, s => s
  | .set n, _ => n
  | .bump n, s => s + n
  | .seq c d, s => run d (run c s)
  | .ifZero c d, s => if s = 0 then run c s else run d s

inductive Big : Cmd → Nat → Nat → Prop
  | skip : Big .skip s s
  | set : Big (.set n) s n
  | bump : Big (.bump n) s (s+n)
  | seq : Big c s u → Big d u v → Big (.seq c d) s v
  | zero : s = 0 → Big c s v → Big (.ifZero c d) s v
  | nonzero : s ≠ 0 → Big d s v → Big (.ifZero c d) s v

theorem bigSound (h : Big c s t) : run c s = t := by
  induction h with
  | skip | set | bump => rfl
  | seq _ _ hc hd => simpa [run,hc] using hd
  | zero z _ ht => simpa [run,z] using ht
  | nonzero nz _ ht => simpa [run,nz] using ht

theorem bigComplete (c : Cmd) (s : Nat) : Big c s (run c s) := by
  induction c generalizing s with
  | skip => exact .skip
  | set n => exact .set
  | bump n => exact .bump
  | seq c d hc hd => exact .seq (hc s) (hd (run c s))
  | ifZero c d hc hd =>
    by_cases z : s = 0
    · simpa [run,z] using (Big.zero (d:=d) z (hc s))
    · simpa [run,z] using (Big.nonzero (c:=c) z (hd s))

abbrev Config := Cmd × Nat

inductive Step : Config → Config → Prop
  | set : Step (.set n,s) (.skip,n)
  | bump : Step (.bump n,s) (.skip,s+n)
  | seqFirst : Step (c,s) (c',s') → Step (.seq c d,s) (.seq c' d,s')
  | seqNext : Step (.seq .skip d,s) (d,s)
  | zero : s = 0 → Step (.ifZero c d,s) (c,s)
  | nonzero : s ≠ 0 → Step (.ifZero c d,s) (d,s)

def meaning (x : Config) : Nat := run x.1 x.2

theorem stepPreserves (h : Step x y) : meaning x = meaning y := by
  induction h with
  | set | bump | seqNext => rfl
  | seqFirst _ ih => simp [meaning,run,show run _ _ = run _ _ from ih]
  | zero z => simp [meaning,run,z]
  | nonzero nz => simp [meaning,run,nz]

inductive Star : Config → Config → Prop
  | refl : Star x x
  | cons : Step x y → Star y z → Star x z

theorem starTrans (h : Star x y) (k : Star y z) : Star x z := by
  induction h with
  | refl => exact k
  | cons s _ ih => exact .cons s (ih k)

def inSequence (d : Cmd) (x : Config) : Config := (.seq x.1 d,x.2)

theorem liftSequence (d : Cmd) (h : Star x y) : Star (inSequence d x) (inSequence d y) := by
  induction h with
  | refl => exact .refl
  | @cons x y z step _ ih =>
    obtain ⟨c,s⟩ := x
    obtain ⟨c',s'⟩ := y
    exact .cons (.seqFirst step) ih

theorem starPreserves (h : Star x y) : meaning x = meaning y := by
  induction h with
  | refl => rfl
  | cons h _ ih => exact (stepPreserves h).trans ih

theorem normalizes (c : Cmd) (s : Nat) : Star (c,s) (.skip,run c s) := by
  induction c generalizing s with
  | skip => exact .refl
  | set n => exact .cons .set .refl
  | bump n => exact .cons .bump .refl
  | seq c d hc hd =>
    have left := liftSequence d (hc s)
    exact starTrans left (.cons .seqNext (hd (run c s)))
  | ifZero c d hc hd =>
    by_cases z : s = 0
    · simpa [run,z] using (Star.cons (Step.zero (d:=d) z) (hc s))
    · simpa [run,z] using (Star.cons (Step.nonzero (c:=c) z) (hd s))

theorem agreement (c : Cmd) (s t : Nat) :
    Big c s t ↔ Star (c,s) (.skip,t) := by
  constructor
  · intro h
    rw [← bigSound h]
    exact normalizes c s
  · intro h
    have equal : run c s = t := starPreserves h
    rw [← equal]
    exact bigComplete c s

def next : Cmd → Nat → Option Config
  | .skip, _ => none
  | .set n, _ => some (.skip,n)
  | .bump n, s => some (.skip,s+n)
  | .seq .skip d, s => some (d,s)
  | .seq c d, s => (next c s).map (inSequence d)
  | .ifZero c d, s => some (if s = 0 then c else d,s)
termination_by c => sizeOf c

theorem nextSound (c : Cmd) (s : Nat) (y : Config) :
    next c s = some y → Step (c,s) y := by
  induction c generalizing s y with
  | skip => simp [next]
  | set n =>
    intro h
    have eq : (.skip,n) = y := Option.some.inj (by simpa [next] using h)
    subst y
    exact .set
  | bump n =>
    intro h
    have eq : (.skip,s+n) = y := Option.some.inj (by simpa [next] using h)
    subst y
    exact .bump
  | ifZero c d _ _ =>
    by_cases z : s = 0 <;> simp [next,z] <;> intro eq <;> subst y
    · exact .zero rfl
    · exact .nonzero z
  | seq c d hc _ =>
    cases c <;> simp only [next, Option.map_eq_some']
    · intro h
      have eq := Option.some.inj h
      subst y
      exact .seqNext
    all_goals
      intro h
      obtain ⟨p,input,eq⟩ := h
      rcases p with ⟨u,v⟩
      subst y
      exact .seqFirst (hc s (u,v) (by simpa only [next] using input))

theorem skipTerminal : ¬ Step (.skip,s) y := by intro h; cases h

theorem nextComplete (h : Step x y) : next x.1 x.2 = some y := by
  induction h with
  | set | bump | seqNext => simp [next]
  | zero z => simp [next,z]
  | nonzero nz => simp [next,nz]
  | @seqFirst c s c' s' d step ih =>
    cases c <;> simp only [next, Prod.fst, Prod.snd] at ih ⊢
    · exact False.elim (skipTerminal step)
    all_goals rw [ih]; rfl

theorem stepDeterministic (h : Step x y) (k : Step x z) : y = z :=
  Option.some.inj ((nextComplete h).symm.trans (nextComplete k))

def trace : Nat → Config → List Config
  | 0, x => [x]
  | fuel+1, x => x :: ((next x.1 x.2).elim [] (trace fuel))

def finish : Nat → Config → Option Nat
  | _, (.skip,s) => some s
  | 0, _ => none
  | fuel+1, x => (next x.1 x.2).bind (finish fuel)

theorem finishSound (fuel : Nat) (x : Config) (v : Nat) :
    finish fuel x = some v → Star x (.skip,v) := by
  induction fuel generalizing x with
  | zero => rcases x with ⟨c,s⟩; cases c <;> simp [finish]; intro h; subst v; exact .refl
  | succ n ih =>
    rcases x with ⟨c,s⟩
    cases c <;> simp only [finish, Option.bind_eq_some]
    · intro h
      have eq := Option.some.inj h
      subst v
      exact .refl
    all_goals
      intro ⟨y, first, rest⟩
      exact .cons (nextSound _ _ _ (by simpa [next] using first)) (ih y rest)

def weight : Cmd → Nat
  | .skip => 0
  | .set _ | .bump _ => 1
  | .seq c d | .ifZero c d => weight c + weight d + 1

theorem stepDecreases (h : Step x y) : weight y.1 < weight x.1 := by
  induction h with
  | set | bump | seqNext | zero | nonzero => simp [weight] <;> omega
  | seqFirst _ ih => simp [weight] at *; omega

theorem nextProgress (c : Cmd) (s : Nat) (active : c ≠ .skip) :
    ∃ y, next c s = some y := by
  induction c generalizing s with
  | skip => contradiction
  | set n => exact ⟨(.skip,n), by simp [next]⟩
  | bump n => exact ⟨(.skip,s+n), by simp [next]⟩
  | ifZero c d _ _ => exact ⟨(if s = 0 then c else d,s), by simp [next]⟩
  | seq c d hc _ =>
    cases c
    · exact ⟨(d,s), by simp [next]⟩
    all_goals
      obtain ⟨y, e⟩ := hc s (by simp)
      exact ⟨inSequence d y, by simp only [next] at e ⊢; rw [e]; rfl⟩

theorem finishComplete (fuel : Nat) (x : Config) (budget : weight x.1 ≤ fuel) :
    finish fuel x = some (meaning x) := by
  induction fuel generalizing x with
  | zero =>
    rcases x with ⟨c,s⟩
    cases c <;> simp [weight] at budget
    rfl
  | succ f ih =>
    rcases x with ⟨c,s⟩
    by_cases done : c = .skip
    · subst c
      rfl
    · obtain ⟨y, h⟩ := nextProgress c s done
      have step := nextSound c s y h
      have lower := stepDecreases step
      have remaining : weight y.1 ≤ f := by
        change weight c ≤ f+1 at budget
        change weight y.1 < weight c at lower
        omega
      have unfold : finish (f+1) (c,s) = (next c s).bind (finish f) := by
        cases c <;> simp_all only [finish, ne_eq, not_true_eq_false]
      rw [unfold,h,Option.some_bind,ih y remaining,stepPreserves step]

def guarded : Cmd := .ifZero (.set 6) (.bump 2)
def orderExample : Cmd := .seq (.set 2) (.bump 3)
theorem guardExercise : run guarded 0 = 6 ∧ run guarded 5 = 7 := by decide
theorem sequenceExercise : trace 3 (orderExample,99) =
    [(orderExample,99),(.seq .skip (.bump 3),2),(.bump 3,2),(.skip,5)] := by simp [orderExample,trace,next,inSequence]
theorem fuelExercise : finish 2 (orderExample,99) = none ∧
    finish 3 (orderExample,99) = some 5 := by simp [orderExample,finish,next,inSequence]


def chain : Nat → Cmd
  | 0 => .skip
  | n+1 => .seq (.bump 1) (chain n)

theorem chainResult (n s : Nat) : run (chain n) s = s+n := by
  induction n generalizing s with
  | zero => rfl
  | succ n ih => simp [chain,run,ih]; omega

theorem chainBudget (n : Nat) : weight (chain n) = 2*n := by
  induction n with
  | zero => rfl
  | succ n ih => simp [chain,weight,ih]; omega

theorem chainSolution (n s : Nat) : finish (2*n) (chain n,s) = some (s+n) := by
  simpa [meaning,chainResult] using finishComplete (2*n) (chain n,s) (by simp [chainBudget])

#print axioms chainResult
#print axioms chainBudget
#print axioms chainSolution
#print axioms bigSound
#print axioms bigComplete
#print axioms stepPreserves
#print axioms starTrans
#print axioms liftSequence
#print axioms starPreserves
#print axioms normalizes
#print axioms agreement
#print axioms nextSound
#print axioms nextComplete
#print axioms stepDeterministic
#print axioms finishSound
#print axioms stepDecreases
#print axioms nextProgress
#print axioms finishComplete
#print axioms guardExercise
#print axioms sequenceExercise
#print axioms fuelExercise

end CounterLang

