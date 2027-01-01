import Init
import Lean.Elab.Tactic.Omega

namespace Timetable

structure Calendar where
  aMask : Nat
  bMask : Nat
  cMask : Nat
  clash : Nat
  orders : Nat

structure SlotTriple where
  a : Nat
  b : Nat
  c : Nat
  deriving DecidableEq

def domain (mask : Nat) : List Nat :=
  (List.range 4).filter mask.testBit

def candidates (p : Calendar) : List SlotTriple :=
  (domain p.aMask).flatMap (fun a => (domain p.bMask).flatMap
      (fun b => (domain p.cMask).map (fun c => ⟨a,b,c⟩)))

def pairRule (different before after : Bool) (x y : Nat) : Bool :=
  (!different || decide (x ≠ y)) && (!before || decide (x < y)) && (!after || decide (y < x))

def ab (p : Calendar) (a b : Nat) : Bool :=
  pairRule (p.clash.testBit 0) (p.orders.testBit 0) (p.orders.testBit 2) a b

def ac (p : Calendar) (a c : Nat) : Bool :=
  pairRule (p.clash.testBit 1) (p.orders.testBit 1) (p.orders.testBit 4) a c

def bc (p : Calendar) (b c : Nat) : Bool :=
  pairRule (p.clash.testBit 2) (p.orders.testBit 3) (p.orders.testBit 5) b c

def rules (p : Calendar) (s : SlotTriple) : Bool := ab p s.a s.b && ac p s.a s.c && bc p s.b s.c

def solve (p : Calendar) : List SlotTriple := (candidates p).filter (rules p)

def contract (p : Calendar) (s : SlotTriple) : Prop :=
  (s.a < 4 ∧ p.aMask.testBit s.a = true) ∧
  (s.b < 4 ∧ p.bMask.testBit s.b = true) ∧
  (s.c < 4 ∧ p.cMask.testBit s.c = true) ∧ rules p s = true

theorem domainExact (m s : Nat) : s ∈ domain m ↔ s < 4 ∧ m.testBit s = true := by
  simp [domain]

theorem exactMembership (p : Calendar) (t : SlotTriple) : t ∈ solve p ↔ contract p t := by
  rcases t with ⟨a,b,c⟩
  simp only [solve, List.mem_filter, candidates, List.mem_flatMap, List.mem_map, contract,
    domainExact, SlotTriple.mk.injEq]
  constructor
  · rintro ⟨⟨a',ha,b',hb,c',hc,rfl,rfl,rfl⟩,ok⟩
    exact ⟨ha,hb,hc,ok⟩
  · rintro ⟨ha,hb,hc,ok⟩
    exact ⟨⟨a,ha,b,hb,c,hc,rfl,rfl,rfl⟩,ok⟩

theorem sound {p : Calendar} {t : SlotTriple} (h : t ∈ solve p) : contract p t :=
  (exactMembership p t).mp h

theorem complete {p : Calendar} {t : SlotTriple} (h : contract p t) : t ∈ solve p :=
  (exactMembership p t).mpr h

theorem rejectPrefix (p : Calendar) (a b c : Nat) (h : ab p a b = false) :
    (⟨a,b,c⟩ : SlotTriple) ∉ solve p := by
  intro member
  have hr := (List.mem_filter.mp member).2
  simp [rules, h] at hr

theorem pairRuleMeaning (different before after : Bool) (x y : Nat) :
    pairRule different before after x y = true ↔
      (different = true → x ≠ y) ∧ (before = true → x < y) ∧ (after = true → y < x) := by
  cases different <;> cases before <;> cases after <;> simp [pairRule, and_assoc]

theorem strictDirectionsConflict (x y : Nat) (d : Bool) :
    pairRule d true true x y = false := by
  cases h : pairRule d true true x y
  · rfl
  · have both : x < y ∧ y < x := by
      have v : ((!d || decide (x ≠ y)) = true ∧ x < y) ∧ y < x := by
        simpa [pairRule] using h
      exact ⟨v.1.2,v.2⟩
    omega

def rank (s : SlotTriple) : Nat := 16*s.a + 4*s.b + s.c

theorem rankUnique (x y : SlotTriple)
    (xb : x.b < 4) (xc : x.c < 4) (yb : y.b < 4) (yc : y.c < 4)
    (eq : rank x = rank y) : x = y := by
  rcases x with ⟨a,b,c⟩
  rcases y with ⟨u,v,w⟩
  simp only [rank] at eq
  change b < 4 at xb
  change c < 4 at xc
  change v < 4 at yb
  change w < 4 at yc
  have ha : a = u := by omega
  have hb : b = v := by omega
  have hc : c = w := by omega
  cases ha
  cases hb
  cases hc
  rfl

theorem completeChain : solve ⟨15,15,15,0,9⟩ =
    [⟨0,1,2⟩,⟨0,1,3⟩,⟨0,2,3⟩,⟨1,2,3⟩] := by decide

theorem emptyCases : solve ⟨15,15,15,0,5⟩ = [] ∧ solve ⟨0,15,15,0,0⟩ = [] := by decide

theorem sharedSlot : solve ⟨4,4,4,0,0⟩ = [⟨2,2,2⟩] ∧
    solve ⟨4,4,4,1,0⟩ = [] := by decide

theorem sameCountDifferentSets :
    (solve ⟨1,15,15,0,0⟩).length = (solve ⟨2,15,15,0,0⟩).length ∧
    solve ⟨1,15,15,0,0⟩ ≠ solve ⟨2,15,15,0,0⟩ := by decide

#print axioms domainExact
#print axioms exactMembership
#print axioms sound
#print axioms complete
#print axioms rejectPrefix
#print axioms pairRuleMeaning
#print axioms strictDirectionsConflict
#print axioms rankUnique
#print axioms completeChain
#print axioms emptyCases
#print axioms sharedSlot
#print axioms sameCountDifferentSets

end Timetable
