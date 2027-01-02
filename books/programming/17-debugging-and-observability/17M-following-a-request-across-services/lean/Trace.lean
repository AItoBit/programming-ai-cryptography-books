import Std
namespace RequestTrace

structure Span where
  traceId : Nat
  ownId : Nat
  parentId : Option Nat
  deriving DecidableEq

def root (tid id : Nat) : Span := ⟨tid, id, none⟩
def child (parent : Span) (id : Nat) : Span := ⟨parent.traceId, id, some parent.ownId⟩

theorem chain_continuity (span : Span) (w s : Nat) :
    (child (child span w) s).traceId = span.traceId ∧
    (child (child span w) s).parentId = some w := ⟨rfl, rfl⟩

theorem separate_requests (a b : Span) (ids : a.traceId ≠ b.traceId) (u v : Nat) :
    (child a u).traceId ≠ (child b v).traceId := ids

theorem split_time (arrival acquired done : Nat)
    (a : arrival ≤ acquired) (b : acquired ≤ done) :
    done - arrival = (acquired - arrival) + (done - acquired) := by omega

theorem siblings_sum_le_parent (start qEnd xStart xEnd finish : Nat)
    (a : start ≤ qEnd) (b : qEnd ≤ xStart) (c : xStart ≤ xEnd) (d : xEnd ≤ finish) :
    (qEnd - start) + (xEnd - xStart) ≤ finish - start := by omega

theorem first_exercise :
    let g := root 1 10
    let w := child g 11
    let s := child w 12
    w.parentId = some 10 ∧ s.parentId = some 11 ∧ s.traceId = 1 := by decide

theorem wait_exercise : 33 - 2 = (32 - 2 : Nat) + (33 - 32 : Nat) := by decide

theorem no_wait_exercise (arrival done : Nat) :
    (arrival - arrival : Nat) = 0 ∧ done - arrival = 0 + (done - arrival) := by simp

#print axioms chain_continuity
#print axioms separate_requests
#print axioms split_time
#print axioms siblings_sum_le_parent
#print axioms first_exercise
#print axioms wait_exercise
#print axioms no_wait_exercise
end RequestTrace
