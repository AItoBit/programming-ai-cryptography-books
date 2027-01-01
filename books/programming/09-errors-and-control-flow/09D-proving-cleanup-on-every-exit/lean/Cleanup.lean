namespace Cleanup

inductive Cmd where
  | skip
  | throw (code : Nat)
  | next (first second : Cmd)
  | handle (body handler : Cmd)
  | usingResource (tag : Nat) (body : Cmd)
  deriving Repr

inductive Outcome where
  | normal
  | raised (code : Nat)
  deriving DecidableEq, Repr

inductive Event where
  | acquire (tag : Nat)
  | release (tag : Nat)
  deriving DecidableEq, Repr

structure Report where
  outcome : Outcome
  events : List Event
  deriving DecidableEq, Repr

def prepend (earlier : List Event) (later : Report) : Report :=
  ⟨later.outcome, earlier ++ later.events⟩

def eval : Cmd → Report
  | .skip => ⟨.normal, []⟩
  | .throw code => ⟨.raised code, []⟩
  | .next first second =>
    let left := eval first
    match left.outcome with
    | .raised _ => left
    | .normal => prepend left.events (eval second)
  | .handle body handler =>
    let left := eval body
    match left.outcome with
    | .normal => left
    | .raised _ => prepend left.events (eval handler)
  | .usingResource tag body =>
    let inner := eval body
    ⟨inner.outcome, .acquire tag :: (inner.events ++ [.release tag])⟩

def walk : List Event → List Nat → Option (List Nat)
  | [], live => some live
  | .acquire tag :: rest, live => walk rest (tag :: live)
  | .release _ :: _, [] => none
  | .release tag :: rest, top :: live =>
    if tag = top then walk rest live else none

theorem walk_append (left right : List Event) (live : List Nat) :
    walk (left ++ right) live = (walk left live).bind (walk right) := by
  induction left generalizing live with
  | nil => rfl
  | cons event rest ih =>
    cases event with
    | acquire tag => simpa [walk] using ih (tag :: live)
    | release tag =>
      cases live with
      | nil => rfl
      | cons top restLive =>
        by_cases h : tag = top <;> simp [walk, h, ih]

theorem balanced (program : Cmd) (live : List Nat) :
    walk (eval program).events live = some live := by
  induction program generalizing live with
  | skip => rfl
  | throw code => rfl
  | next first second ihFirst ihSecond =>
    cases h : (eval first).outcome <;> simp [eval, h, prepend, walk_append, ihFirst, ihSecond]
  | handle body handler ihBody ihHandler =>
    cases h : (eval body).outcome <;> simp [eval, h, prepend, walk_append, ihBody, ihHandler]
  | usingResource tag body ih =>
    simp [eval, walk, walk_append, ih]

theorem outcomeUnchangedByCleanup (body : Cmd) (tag : Nat) :
    (eval (.usingResource tag body)).outcome = (eval body).outcome := rfl

theorem sequenceStopsAfterThrow (first second : Cmd) (code : Nat)
    (thrown : (eval first).outcome = .raised code) :
    eval (.next first second) = eval first := by simp [eval, thrown]

def nestedFail : Cmd := .usingResource 7 (.usingResource 3 (.throw 11))
def recovery : Cmd := .handle nestedFail (.usingResource 4 .skip)
def handlerFails : Cmd := .handle (.usingResource 2 (.throw 11)) (.usingResource 6 (.throw 12))

def dropFirstRelease : List Event → List Event
  | [] => []
  | .release _ :: rest => rest
  | .acquire tag :: rest => .acquire tag :: dropFirstRelease rest

theorem exerciseNested :
    eval nestedFail = ⟨.raised 11,[.acquire 7,.acquire 3,.release 3,.release 7]⟩ := by decide

theorem exerciseRecovery :
    eval recovery = ⟨.normal,[.acquire 7,.acquire 3,.release 3,.release 7,.acquire 4,.release 4]⟩ := by decide

theorem exerciseHandlerFails :
    eval handlerFails = ⟨.raised 12,[.acquire 2,.release 2,.acquire 6,.release 6]⟩ := by decide

theorem exerciseCleanupFault :
    walk (dropFirstRelease (eval (.usingResource 7 .skip)).events) [] = some [7] ∧
    walk (dropFirstRelease (eval nestedFail).events) [] = none := by decide

theorem exerciseIncorrectOrder :
    walk [.acquire 7,.acquire 3,.release 7,.release 3] [] = none := by decide

#print axioms walk_append
#print axioms balanced
#print axioms outcomeUnchangedByCleanup
#print axioms sequenceStopsAfterThrow
#print axioms exerciseNested
#print axioms exerciseRecovery
#print axioms exerciseHandlerFails
#print axioms exerciseCleanupFault
#print axioms exerciseIncorrectOrder

end Cleanup
