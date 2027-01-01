import Lean.Elab.Tactic.Omega

namespace Lending

inductive Status where
  | fresh | renewed
  deriving DecidableEq, Repr

structure Loan (status : Status) where
  id : Nat
  due : Nat
  last : Nat
  deriving DecidableEq, Repr

inductive Problem where
  | before | overdue | overflow
  deriving DecidableEq, Repr

def checkout (ceiling id start : Nat) : Except Problem (Loan .fresh) :=
  if start + 14 ≤ ceiling then .ok ⟨id,start+14,start⟩ else .error .overflow

def renew (ceiling : Nat) (loan : Loan .fresh) (day : Nat) : Except Problem (Loan .renewed) :=
  if day < loan.last then .error .before
  else if loan.due < day then .error .overdue
  else if loan.due + 7 ≤ ceiling then .ok ⟨loan.id,loan.due+7,day⟩
  else .error .overflow

def returnAt (loan : Loan status) (day : Nat) : Except Problem (Nat × Nat) :=
  if day < loan.last then .error .before else .ok (loan.id,day-loan.due)

theorem checkoutSound (ceiling id start : Nat) (loan : Loan .fresh)
    (h : checkout ceiling id start = .ok loan) :
    loan.id = id ∧ loan.last = start ∧ loan.due = start+14 ∧ loan.due ≤ ceiling := by
  by_cases b : start + 14 ≤ ceiling <;> simp [checkout,b] at h
  subst loan
  simp [b]

theorem renewSound (ceiling day : Nat) (old : Loan .fresh) (new : Loan .renewed)
    (h : renew ceiling old day = .ok new) :
    old.last ≤ day ∧ day ≤ old.due ∧ new.id = old.id ∧ new.last = day ∧
    new.due = old.due+7 ∧ new.due ≤ ceiling := by
  by_cases a : day < old.last <;> by_cases b : old.due < day <;>
    by_cases c : old.due + 7 ≤ ceiling <;> simp [renew,a,b,c] at h
  subst new
  simp [c]
  omega

theorem returnSameId (loan : Loan status) (day id late : Nat)
    (h : returnAt loan day = .ok (id,late)) :
    id = loan.id ∧ late = day-loan.due ∧ loan.last ≤ day := by
  by_cases b : day < loan.last <;> simp [returnAt,b] at h
  obtain ⟨first,second⟩ := h
  omega

inductive Action where
  | checkout | renew | returnBook

inductive Slot where
  | available | fresh | renewed

inductive Transition : Slot → Action → Slot → Prop
  | checkout : Transition .available .checkout .fresh
  | renew : Transition .fresh .renew .renewed
  | returnFresh : Transition .fresh .returnBook .available
  | returnRenewed : Transition .renewed .returnBook .available

theorem cannotRenewAvailable (target : Slot) : ¬ Transition .available .renew target := by
  intro h
  cases h

theorem cannotRenewTwice (target : Slot) : ¬ Transition .renewed .renew target := by
  intro h
  cases h

def modelLoan : Loan .fresh := ⟨19,24,10⟩

theorem dueExercise : renew 100 modelLoan 24 = .ok ⟨19,31,24⟩ ∧
    renew 100 modelLoan 25 = .error .overdue := by exact ⟨rfl,rfl⟩

theorem rollbackExercise : returnAt modelLoan 25 = .ok (19,1) ∧
    returnAt (⟨19,31,13⟩ : Loan .renewed) 12 = .error .before := by exact ⟨rfl,rfl⟩

theorem overflowExercise :
    let maxDay := 4294967295
    checkout maxDay 19 4294967282 = .error .overflow ∧
    renew maxDay (⟨19,maxDay,4294967281⟩ : Loan .fresh) 4294967281 = .error .overflow := by exact ⟨rfl,rfl⟩

#print axioms checkoutSound
#print axioms renewSound
#print axioms returnSameId
#print axioms cannotRenewAvailable
#print axioms cannotRenewTwice
#print axioms dueExercise
#print axioms rollbackExercise
#print axioms overflowExercise

end Lending

