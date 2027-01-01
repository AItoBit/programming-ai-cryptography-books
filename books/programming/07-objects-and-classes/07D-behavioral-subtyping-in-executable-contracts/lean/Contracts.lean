namespace BehavioralContracts

structure Stack where
  capacity : Nat
  contents : List Int
  deriving DecidableEq, Repr

def valid (s : Stack) : Prop :=
  0 < s.capacity ∧ s.contents.length ≤ s.capacity

def putPre (s : Stack) : Prop := s.contents.length < s.capacity

def putPost (before : Stack) (value : Int) (after : Stack) : Prop :=
  after.capacity = before.capacity ∧ after.contents = before.contents ++ [value]

def put (s : Stack) (value : Int) : Stack :=
  {s with contents := s.contents ++ [value]}

theorem putPreserves (s : Stack) (v : Int) (h : valid s) (room : putPre s) :
    valid (put s v) ∧ putPost s v (put s v) := by
  refine ⟨⟨h.1, ?_⟩, rfl, rfl⟩
  simp only [put, List.length_append, List.length_cons, List.length_nil, Nat.zero_add]
  exact room

def popPre (s : Stack) : Prop := 0 < s.contents.length

def popPost (before after : Stack) : Prop :=
  after.capacity = before.capacity ∧
  after.contents = before.contents.take (before.contents.length - 1) ∧
  after.contents.length + 1 = before.contents.length

def pop (s : Stack) : Stack :=
  {s with contents := s.contents.take (s.contents.length - 1)}

theorem popPreserves (s : Stack) (h : valid s) (occupied : popPre s) :
    valid (pop s) ∧ popPost s (pop s) := by
  have bound : s.contents.length - 1 ≤ s.contents.length := Nat.sub_le _ _
  have takeLength : (pop s).contents.length = s.contents.length - 1 := by
    simp [pop, List.length_take, Nat.min_eq_left bound]
  refine ⟨⟨h.1, ?_⟩, rfl, rfl, ?_⟩
  · rw [takeLength]
    exact Nat.le_trans bound h.2
  · rw [takeLength]
    unfold popPre at occupied
    omega

structure Audited where
  base : Stack
  writes : Nat
  deriving DecidableEq, Repr

def bump (limit count : Nat) : Nat := if count < limit then count + 1 else count

def auditedPut (limit : Nat) (s : Audited) (v : Int) : Audited :=
  ⟨put s.base v, bump limit s.writes⟩

def auditedPop (s : Audited) : Audited := {s with base := pop s.base}

theorem auditedRefinesPut (limit : Nat) (s : Audited) (v : Int)
    (h : valid s.base) (room : putPre s.base) :
    valid (auditedPut limit s v).base ∧ putPost s.base v (auditedPut limit s v).base :=
  putPreserves s.base v h room

theorem auditedRefinesPop (s : Audited)
    (h : valid s.base) (occupied : popPre s.base) :
    valid (auditedPop s).base ∧ popPost s.base (auditedPop s).base :=
  popPreserves s.base h occupied

theorem bumpCase (limit count : Nat) (within : count ≤ limit) :
    bump limit count = min limit (count+1) := by
  unfold bump
  by_cases less : count < limit
  · simp [less, Nat.min_eq_right (Nat.succ_le_of_lt less)]
  · have equal : count = limit := Nat.le_antisymm within (Nat.le_of_not_gt less)
    subst count
    simp

def droppingPut (s : Stack) (v : Int) : Stack :=
  if s.contents.getLast? == some v then s else put s v

def singleton : Stack := ⟨2,[7]⟩

theorem exerciseBroken :
    valid singleton ∧ putPre singleton ∧
    droppingPut singleton 7 = singleton ∧ ¬putPost singleton 7 (droppingPut singleton 7) := by
  unfold valid putPre putPost
  decide

def initial : Audited := ⟨⟨3,[]⟩,0⟩
def full : Audited := auditedPut 100 (auditedPut 100 (auditedPut 100 initial 7) 7) (-2)
def popped : Audited := auditedPop full
def restored : Audited := auditedPut 100 popped 5

theorem exerciseAudit :
    full.base.contents = [7,7,-2] ∧ popped.base.contents = [7,7] ∧
    restored.base.contents = [7,7,5] ∧ restored.writes = 4 :=
  by decide

theorem exerciseBounds :
    ¬putPre full.base ∧ ¬popPre initial.base ∧
    bump (2^64-1) (2^64-1) = (2^64-1) := by
  unfold putPre popPre
  decide

#print axioms putPreserves
#print axioms popPreserves
#print axioms auditedRefinesPut
#print axioms auditedRefinesPop
#print axioms bumpCase
#print axioms exerciseBroken
#print axioms exerciseAudit
#print axioms exerciseBounds
end BehavioralContracts
