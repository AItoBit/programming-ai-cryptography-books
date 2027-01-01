import Machine

namespace InstructionSet
open RunningMachine

def advance (s : State) : State := { s with pc := s.pc + 1 }

inductive Execute : Op → State → State → Prop where
  | movi (s r v) : Execute (.movi r v) s (put (advance s) r v)
  | load (s r p) : Execute (.load r p) s (put (advance s) r (s.mem (get s p)))
  | add (s r t) : Execute (.add r t) s (put (advance s) r (word (get s r + get s t)))
  | addi (s r i) : Execute (.addi r i) s (put (advance s) r (addImmediate (get s r) i))
  | dec (s r) : Execute (.dec r) s (put (advance s) r (decrement (get s r)))
  | jnzZero (s r j) (hz : get s r = 0) : Execute (.jnz r j) s (advance s)
  | jnzNonzero (s r j) (hn : get s r ≠ 0) :
      Execute (.jnz r j) s { (advance s) with pc := j }
  | store (s r p) : Execute (.store r p) s
      { (advance s) with mem := fun a => if a = get s p then get s r else s.mem a }
  | halt (s) : Execute .halt s { (advance s) with halted := true }

theorem executeSound (op : Op) (s : State) : Execute op s (execute op s) := by
  cases op with
  | movi r v => exact .movi s r v
  | load r p => exact .load s r p
  | add r t => exact .add s r t
  | addi r i => exact .addi s r i
  | dec r => exact .dec s r
  | jnz r j =>
    by_cases h : get s r = 0
    · simpa [execute, advance, h] using Execute.jnzZero s r j h
    · simpa [execute, advance, h] using Execute.jnzNonzero s r j h
  | store r p => exact .store s r p
  | halt => exact .halt s

theorem executeComplete {op : Op} {s t : State} (h : Execute op s t) :
    execute op s = t := by
  cases h <;> simp [execute, advance, *]

inductive Step (p : List Nat) : State → State → Prop where
  | retire {s t : State} {bits : Nat} {op : Op}
      (running : s.halted = false) (fetch : p[s.pc]? = some bits)
      (decoded : decode bits = some op) (exec : Execute op s t) : Step p s t

theorem stepComplete {p : List Nat} {s t : State} (h : Step p s t) :
    step p s = some t := by
  cases h with
  | retire running fetch decoded exec =>
    simp [step, running, fetch, decoded, executeComplete exec]

theorem stepSound {p : List Nat} {s t : State} (h : step p s = some t) : Step p s t := by
  have hrun : s.halted = false := by
    cases hp : s.halted
    · rfl
    · simp [step, hp] at h
  cases hf : p[s.pc]? with
  | none => simp [step, hrun, hf] at h
  | some bits =>
    cases hd : decode bits with
    | none => simp [step, hrun, hf, hd] at h
    | some op =>
      have he : execute op s = t := by simpa [step, hrun, hf, hd] using h
      rw [← he]
      exact .retire hrun hf hd (executeSound op s)

theorem stepDeterminism {p : List Nat} {s x y : State}
    (hx : Step p s x) (hy : Step p s y) : x = y :=
  (Option.some.inj ((stepComplete hx).symm.trans (stepComplete hy)))

theorem haltedQuiescent (p : List Nat) (s t : State) (h : s.halted = true) :
    ¬ Step p s t := by
  intro hs
  have eq := stepComplete hs
  simp [step, h] at eq

theorem illegalQuiescent (p : List Nat) (s t : State) (bits : Nat)
    (fetch : p[s.pc]? = some bits) (bad : decode bits = none) : ¬ Step p s t := by
  intro hs
  have eq := stepComplete hs
  cases h : s.halted <;> simp [step, h, fetch, bad] at eq

inductive Steps (p : List Nat) : Nat → State → State → Prop where
  | zero (s) : Steps p 0 s s
  | next {n s t u} (h : Step p s t) (tail : Steps p n t u) : Steps p (n+1) s u

theorem boundedDeterminism {p : List Nat} {n : Nat} {s x y : State}
    (hx : Steps p n s x) (hy : Steps p n s y) : x = y := by
  induction hx with
  | zero => cases hy; rfl
  | next h tail ih =>
    cases hy with
    | next h' tail' =>
      have eq := stepDeterminism h h'
      cases eq
      exact ih tail'

theorem branchDisjoint (s : State) (r : Nat) :
    ¬ (get s r = 0 ∧ get s r ≠ 0) := by
  intro h
  exact h.2 h.1

theorem pcIsPostStep : (step [0x7000] {}).map (fun s => (s.pc,s.halted)) = some (1,true) := by decide

theorem storeIsObservable :
    ((step [0x6100] { r0 := 42, r1 := 17 }).map (fun s => s.mem 17)) = some 42 ∧
    ((step [0x6100] { r0 := 42, r1 := 17 }).map (fun s => s.mem 18)) = some 0 := by decide

theorem moduloAtBoundary : (step [0x3001] { r0 := 65535 }).map (fun s => s.r0) = some 0 := by decide

#print axioms executeSound
#print axioms executeComplete
#print axioms stepSound
#print axioms stepComplete
#print axioms stepDeterminism
#print axioms haltedQuiescent
#print axioms illegalQuiescent
#print axioms boundedDeterminism
#print axioms branchDisjoint
#print axioms pcIsPostStep
#print axioms storeIsObservable
#print axioms moduloAtBoundary

end InstructionSet
