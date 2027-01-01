import Init
import Lean.Elab.Tactic.Omega

namespace EnergyBudget

def memWords : Nat := 2^20
def word (a : Nat) : Nat := a % 2^64

inductive Term where
  | add (v : Nat)
  | touch (stride : Nat)
  | seq (x y : Term)
  | repeat (n : Nat) (body : Term)

structure State where
  acc : Nat := 0
  cursor : Nat := 0
  mem : Nat → Nat := fun _ => 1

def cost : Term → Nat
  | .add _ | .touch _ => 1
  | .seq x y => cost x + cost y
  | .repeat n child => n * (1 + cost child)

def loop (body : State → State × Nat) : Nat → State → State × Nat
  | 0, s => (s, 0)
  | n+1, s =>
    let u := body s
    let v := loop body n u.1
    (v.1, 1 + u.2 + v.2)

def eval : Term → State → State × Nat
  | .add v, s => ({ s with acc := word (s.acc+v) },1)
  | .touch stride, s =>
    let k := (s.cursor+stride) % memWords
    ({ s with cursor := k, mem := fun a => if a=k then word (s.mem a+1) else s.mem a },1)
  | .seq a b, s =>
    let u := eval a s
    let v := eval b u.1
    (v.1,u.2+v.2)
  | .repeat n body, s => loop (eval body) n s

theorem loopCost (body : State → State × Nat) (charge : Nat)
    (h : ∀ s, (body s).2 = charge) (n : Nat) (s : State) :
    (loop body n s).2 = n * (1 + charge) := by
  induction n generalizing s with
  | zero => simp [loop]
  | succ n ih =>
    simp [loop, h, ih, Nat.add_mul, Nat.add_comm]

theorem evalCost (t : Term) (s : State) : (eval t s).2 = cost t := by
  induction t generalizing s with
  | add v => rfl
  | touch n => rfl
  | seq x y hx hy => simp [eval, cost, hx, hy]
  | «repeat» n body ih => exact loopCost (eval body) (cost body) ih n s

inductive Certificate where
  | add (value claim : Nat)
  | touch (stride claim : Nat)
  | seq (claim : Nat) (left right : Certificate)
  | repeat (n claim : Nat) (body : Certificate)

def claim : Certificate → Nat
  | .add _ k | .touch _ k | .seq k _ _ | .repeat _ k _ => k

def program : Certificate → Term
  | .add v _ => .add v
  | .touch d _ => .touch d
  | .seq _ a b => .seq (program a) (program b)
  | .repeat n _ child => .repeat n (program child)

def valid : Certificate → Bool
  | .add _ k | .touch _ k => decide (k = 1)
  | .seq k a b => valid a && valid b && decide (k = claim a + claim b)
  | .repeat n k a => valid a && decide (k = n * (1 + claim a))

theorem certifiedCost (c : Certificate) (h : valid c = true) :
    cost (program c) = claim c := by
  induction c with
  | add v k => simpa [valid, program, cost, claim, eq_comm] using h
  | touch d k => simpa [valid, program, cost, claim, eq_comm] using h
  | seq k a b ha hb =>
    have parts : (valid a = true ∧ valid b = true) ∧ k = claim a + claim b := by simpa [valid] using h
    simp [program, claim, cost, ha parts.1.1, hb parts.1.2, parts.2]
  | «repeat» n k a ha =>
    have parts : valid a = true ∧ k = n * (1 + claim a) := by simpa [valid] using h
    simp [program, claim, cost, ha parts.1, parts.2]

theorem certificateSound (c : Certificate) (h : valid c = true) (s : State) :
    (eval (program c) s).2 = claim c :=
  (evalCost (program c) s).trans (certifiedCost c h)

theorem cursorInBounds (s : State) (stride : Nat) : (eval (.touch stride) s).1.cursor < memWords :=
  Nat.mod_lt _ (by decide)

theorem otherCellUntouched (s : State) (d a : Nat) (h : a ≠ (s.cursor+d)%memWords) :
    (eval (.touch d) s).1.mem a = s.mem a := by simp [eval, h]

theorem equalFixtureTicks :
    cost (.repeat 1048576 (.touch 1)) = 2097152 ∧
    cost (.repeat 1048576 (.touch 4097)) = 2097152 := by decide

theorem stridedHasInverse : (4097 * 1044481 : Nat) % memWords = 1 := by decide

theorem nestedFixture :
    valid (.seq 9 (.repeat 4 8 (.add 3 1)) (.touch 1 1)) = true ∧
    (eval (.seq (.repeat 4 (.add 3)) (.touch 1)) {}).1.acc = 12 := by decide

theorem hiddenLocalLieRejected : valid (.seq 2 (.add 7 0) (.touch 1 2)) = false := by decide

theorem energyBound (charges : List Nat) (e : Nat) (h : ∀ x ∈ charges, x ≤ e) :
    charges.sum ≤ charges.length * e := by
  induction charges with
  | nil => simp
  | cons x xs ih =>
    have hx := h x (List.mem_cons.mpr (Or.inl rfl))
    have ht := ih (fun a ha => h a (List.mem_cons.mpr (Or.inr ha)))
    simp only [List.sum_cons, List.length_cons, Nat.add_mul, Nat.one_mul]
    omega

def delta (before after range : Nat) : Nat :=
  if before ≤ after then after-before else range-before+after

theorem wrappedDelta (before after range : Nat) (h : after < before)
    (bounded : before ≤ range) :
    delta before after range + before = range + after := by
  have no : ¬ before ≤ after := by omega
  simp [delta, no]
  omega

theorem deltaFixture : delta 98 2 100 = 4 := by decide

#print axioms loopCost
#print axioms evalCost
#print axioms certifiedCost
#print axioms certificateSound
#print axioms cursorInBounds
#print axioms otherCellUntouched
#print axioms equalFixtureTicks
#print axioms stridedHasInverse
#print axioms nestedFixture
#print axioms hiddenLocalLieRejected
#print axioms energyBound
#print axioms wrappedDelta
#print axioms deltaFixture

end EnergyBudget
