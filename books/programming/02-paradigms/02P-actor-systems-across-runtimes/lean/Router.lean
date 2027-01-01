import Init
namespace LocalRouter

inductive Outcome where
  | clean
  | before
  | after
  deriving DecidableEq

structure Sink where
  offers : Nat := 0
  applied : Nat := 0
  suppressed : Nat := 0
  deriving DecidableEq

def offer (dedup : Bool) (s : Sink) : Sink :=
  if dedup && decide (0 < s.applied) then
    {s with offers := s.offers+1, suppressed := s.suppressed+1}
  else {s with offers := s.offers+1, applied := s.applied+1}

def attempt (dedup : Bool) (o : Outcome) (s : Sink) : Bool × Sink :=
  match o with
  | .clean => (true,offer dedup s)
  | .before => (false,s)
  | .after => (false,offer dedup s)

def replay (dedup : Bool) (o : Outcome) : Nat × Sink :=
  let (ack,s) := attempt dedup o {}
  if ack then (1,s) else (2,(attempt dedup .clean s).2)

theorem cleanOnce (d : Bool) : replay d .clean = (1,⟨1,1,0⟩) := by cases d <;> decide

theorem beforeExit (d : Bool) : replay d .before = (2,⟨1,1,0⟩) := by cases d <;> decide

theorem afterExitDuplicates : replay false .after = (2,⟨2,2,0⟩) := by decide

theorem afterExitDeduplicates : replay true .after = (2,⟨2,1,1⟩) := by decide

theorem dedupPreservesBound (s : Sink) (h : s.applied ≤ 1) : (offer true s).applied ≤ 1 := by
  cases n : s.applied with
  | zero => simp [offer,n]
  | succ j => simpa [offer,n] using h

theorem repeatedOffersAtMostOnce (s : Sink) (h : s.applied ≤ 1) (n : Nat) :
    ((List.range n).foldl (fun acc _ => offer true acc) s).applied ≤ 1 := by
  induction n with
  | zero => exact h
  | succ n ih =>
    rw [List.range_succ, List.foldl_append]
    exact dedupPreservesBound _ ih

#print axioms cleanOnce
#print axioms beforeExit
#print axioms afterExitDuplicates
#print axioms afterExitDeduplicates
#print axioms dedupPreservesBound
#print axioms repeatedOffersAtMostOnce
end LocalRouter
