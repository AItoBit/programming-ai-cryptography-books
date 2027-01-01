namespace QueueHistory
inductive Action where
  | put (value : Nat)
  | pop (value : Option Nat)
  deriving DecidableEq
structure Call where
  starts : Nat
  ends : Nat
  action : Action

def ready (c : Call) (pending : List Call) : Bool :=
  pending.all (fun other => decide (c.starts ≤ other.ends))

def step (q : List Nat) : Action → Option (List Nat)
  | .put x => some (q ++ [x])
  | .pop want => if q.head? = want then some q.tail else none

def pick : List Call → Nat → Option (Call × List Call)
  | [], _ => none
  | x :: xs, 0 => some (x,xs)
  | x :: xs, n+1 => (pick xs n).map (fun (chosen,rest) => (chosen,x::rest))

def check : List Nat → List Call → List Nat → Option (List Nat)
  | [], todo, q => if todo.isEmpty then some q else none
  | pos::tail, todo, q => do
    let (item,rest) ← pick todo pos
    if ready item todo then
      let next ← step q item.action
      check tail rest next
    else none

inductive Legal : List Nat → List Call → List Nat → List Nat → Prop where
  | finished (q : List Nat) : Legal [] [] q q
  | extend {pos item rest todo tail q next final}
      (selected : pick todo pos = some (item,rest))
      (eligible : ready item todo = true)
      (transition : step q item.action = some next)
      (suffix : Legal tail rest next final) : Legal (pos::tail) todo q final

theorem checkSound (choices : List Nat) (todo : List Call) (q final : List Nat)
    (accepted : check choices todo q = some final) : Legal choices todo q final := by
  induction choices generalizing todo q with
  | nil =>
    cases todo with
    | nil =>
      have eq : q = final := Option.some.inj accepted
      subst final
      exact Legal.finished q
    | cons c cs => simp [check] at accepted
  | cons pos tail ih =>
    cases selected : pick todo pos with
    | none => simp [check, selected] at accepted
    | some selectedPair =>
      obtain ⟨item,rest⟩ := selectedPair
      cases eligible : ready item todo with
      | false => simp [check, selected, eligible] at accepted
      | true =>
        cases transition : step q item.action with
        | none => simp [check, selected, eligible, transition] at accepted
        | some next =>
          have h : check tail rest next = some final := by
            simpa [check, selected, eligible, transition] using accepted
          exact Legal.extend selected eligible transition (ih rest next h)

theorem noEarlierPredecessor (c : Call) (pending : List Call) (earlier : Call)
    (h : ready c pending = true) (mem : earlier ∈ pending) : c.starts ≤ earlier.ends := by
  unfold ready at h
  simpa using (List.all_eq_true.mp h) earlier mem

def overlap : List Call := [⟨0,5,.put 7⟩,⟨1,6,.pop none⟩]
def nonoverlap : List Call := [⟨0,1,.put 7⟩,⟨2,3,.pop none⟩]

theorem exerciseOverlap : check [1,0] overlap [] = some [7] := by decide
theorem exerciseForged : check [1,0] nonoverlap [] = none := by decide
theorem exerciseEmpty : check [] [] [] = some [] := rfl

#print axioms checkSound
#print axioms noEarlierPredecessor
#print axioms exerciseOverlap
#print axioms exerciseForged
#print axioms exerciseEmpty
end QueueHistory
