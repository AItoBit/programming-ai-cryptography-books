import Lean.Elab.Tactic.Omega

namespace DebugReplay

inductive Cmd where
  | skip (atId : Nat)
  | bump (atId amount : Nat)
  | set (atId value : Nat)
  | seq (atId : Nat) (left right : Cmd)
  | repeat (atId count : Nat) (body : Cmd)
  | zero (atId : Nat) (yes no : Cmd)
  deriving DecidableEq, Repr

def sites : Cmd → List Nat
  | .skip i | .bump i _ | .set i _ => [i]
  | .seq i l r | .zero i l r => i :: (sites l ++ sites r)
  | .repeat i _ b => i :: sites b

structure Event where
  source : Nat
  rest : Cmd
  value : Nat
  deriving DecidableEq, Repr

def step : Cmd → Nat → Option Event
  | .skip _, _ => none
  | .bump i m, s => some ⟨i,.skip i,s+m⟩
  | .set i n, _ => some ⟨i,.skip i,n⟩
  | .seq i l r, s =>
    match step l s with
    | none => some ⟨i,r,s⟩
    | some e => some ⟨e.source,.seq i e.rest r,e.value⟩
  | .repeat i 0 _, s => some ⟨i,.skip i,s⟩
  | .repeat i (n+1) b, s => some ⟨i,.seq i b (.repeat i n b),s⟩
  | .zero i y n, s => some ⟨i,if s = 0 then y else n,s⟩

theorem stepOrigin (c : Cmd) (s : Nat) (e : Event) (h : step c s = some e) :
    e.source ∈ sites c ∧ ∀ i ∈ sites e.rest, i ∈ sites c := by
  induction c generalizing s e with
  | skip => simp [step] at h
  | bump | set =>
    simp [step] at h
    subst e
    simp [sites]
  | seq i l r ih _ =>
    cases before : step l s with
    | none =>
      simp [step,before] at h
      subst e
      exact ⟨by simp [sites],fun j hj => by simp [sites,hj]⟩
    | some child =>
      simp [step,before] at h
      subst e
      obtain ⟨origin, all⟩ := ih _ _ before
      exact ⟨by simp [sites,origin], by
        intro j hj
        simp only [sites,List.mem_cons,List.mem_append] at hj ⊢
        rcases hj with eq | a | b
        · exact Or.inl eq
        · exact Or.inr (Or.inl (all j a))
        · exact Or.inr (Or.inr b)⟩
  | «repeat» i n b _ =>
    cases n <;> simp [step] at h <;> subst e
    · exact ⟨by simp [sites],fun j hj => by simpa [sites] using Or.inl (b := j ∈ sites b) (by simpa [sites] using hj)⟩
    · refine ⟨by simp [sites],?_⟩
      intro j hj
      simp only [sites,List.mem_cons,List.mem_append] at hj ⊢
      rcases hj with hi | hb | hi | hb
      · exact Or.inl hi
      · exact Or.inr hb
      · exact Or.inl hi
      · exact Or.inr hb
  | zero i y n _ _ =>
    by_cases z : s = 0 <;> simp [step,z] at h <;> subst e
    · exact ⟨by simp [sites],fun j hj => by simp [sites,hj]⟩
    · exact ⟨by simp [sites],fun j hj => by simp [sites,hj]⟩

def iter (f : Nat → Nat) : Nat → Nat → Nat
  | 0, s => s
  | n+1, s => iter f n (f s)

def eval : Cmd → Nat → Nat
  | .skip _, s => s
  | .bump _ m, s => s+m
  | .set _ n, _ => n
  | .seq _ l r, s => eval r (eval l s)
  | .repeat _ n b, s => iter (eval b) n s
  | .zero _ y n, s => if s = 0 then eval y s else eval n s

theorem noStepSkip (c : Cmd) (s : Nat) (h : step c s = none) : eval c s = s := by
  cases c with
  | skip => rfl
  | seq i l r => cases hchild : step l s <;> simp [step,hchild] at h
  | «repeat» i n b => cases n <;> simp [step] at h
  | bump | set | zero => simp [step] at h

theorem meaningPreserved (c : Cmd) (s : Nat) (e : Event) (h : step c s = some e) :
    eval e.rest e.value = eval c s := by
  induction c generalizing s e with
  | skip => simp [step] at h
  | bump | set =>
    simp [step] at h
    subst e
    first | rfl | simp [eval]
  | zero i y n _ _ =>
    by_cases z : s = 0 <;> simp [step,z] at h <;> subst e <;> simp [eval,z]
  | «repeat» i n b _ =>
    cases n <;> simp [step] at h <;> subst e <;> simp [eval,iter]
  | seq i l r ih _ =>
    cases before : step l s with
    | none =>
      simp [step,before] at h
      subst e
      simp [eval,noStepSkip _ _ before]
    | some child =>
      simp [step,before] at h
      subst e
      simp [eval,ih _ _ before]

def replay : Nat → Cmd → Nat → Option Nat
  | 0, .skip _, s => some s
  | 0, _, _ => none
  | k+1, c, s =>
    match step c s with
    | none => some s
    | some event => replay k event.rest event.value

theorem replaySound (fuel : Nat) (c : Cmd) (s v : Nat) (h : replay fuel c s = some v) :
    eval c s = v := by
  induction fuel generalizing c s v with
  | zero => cases c <;> simp [replay] at h; simpa [eval] using h
  | succ n ih =>
    cases result : step c s with
    | none =>
      simp [replay,result] at h
      exact (noStepSkip c s result).trans h
    | some event =>
      simp [replay,result] at h
      exact (meaningPreserved _ _ _ result).symm.trans (ih _ _ _ h)

def nested : Cmd := .repeat 0 2 (.repeat 1 2 (.bump 2 2))

theorem nestedSolution : replay 30 nested 0 = some 8 := by decide

theorem unrollSolution :
    step (.repeat 4 2 (.bump 6 3)) 7 =
      some ⟨4,.seq 4 (.bump 6 3) (.repeat 4 1 (.bump 6 3)),7⟩ := by decide

theorem branchSolution :
    step (.zero 2 (.bump 3 2) (.set 4 1)) 0 = some ⟨2,.bump 3 2,0⟩ ∧
    step (.zero 2 (.bump 3 2) (.set 4 1)) 9 = some ⟨2,.set 4 1,9⟩ := by decide

#print axioms stepOrigin
#print axioms noStepSkip
#print axioms meaningPreserved
#print axioms replaySound
#print axioms nestedSolution
#print axioms unrollSolution
#print axioms branchSolution

end DebugReplay

