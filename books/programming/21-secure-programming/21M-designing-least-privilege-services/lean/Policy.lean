import Std
namespace Documents
inductive Role where
  | viewer | editor | admin | unknown
  deriving DecidableEq
inductive Action where
  | read | update | delete | other
  deriving DecidableEq
structure Metadata where
  owner : Nat
  visible : Bool
  deriving DecidableEq
structure Document where
  metadata : Metadata
  body : Nat
  deriving DecidableEq

def allowed (role : Role) (actor : Nat) (meta : Metadata) (action : Action) : Bool :=
  decide (action ≠ .other) &&
    (decide (role = .admin) ||
      (decide (role = .editor ∧ actor = meta.owner)) ||
      (decide (role = .viewer ∨ role = .editor) && meta.visible && decide (action = .read)))

def step (role : Role) (id : Nat) (a : Action) (body : Nat) : Option Document → Option Document
  | none => none
  | some doc =>
    if allowed role id doc.metadata a then
      match a with
      | .update => some {doc with body := body}
      | .delete => none
      | _ => some doc
    else some doc

theorem denied_keeps (role : Role) (id : Nat) (action : Action) (body : Nat) (doc : Document)
    (denied : allowed role id doc.metadata action = false) :
    step role id action body (some doc) = some doc := by simp [step, denied]

theorem read_keeps (role : Role) (id body : Nat) (state : Option Document) :
    step role id .read body state = state := by
  cases state with
  | none => rfl
  | some doc => by_cases h : allowed role id doc.metadata .read <;> simp [step, h]

theorem nonowner_update (meta : Metadata) (actor : Nat) (notOwner : actor ≠ meta.owner) :
    allowed .editor actor meta .update = false := by simp [allowed, notOwner]

theorem unknown_default (meta : Metadata) (actor : Nat) (action : Action) :
    allowed .unknown actor meta action = false := by simp [allowed]

theorem public_is_readable :
    allowed .viewer 2 ⟨1,true⟩ .read = true ∧
    allowed .viewer 2 ⟨1,false⟩ .read = false := ⟨rfl,rfl⟩

theorem editor_owner_example :
    step .editor 1 .update 77 (some ⟨⟨1,false⟩, 14⟩) = some ⟨⟨1,false⟩, 77⟩ := rfl

theorem admin_cannot_use_unknown (m : Metadata) (actor : Nat) :
    allowed .admin actor m .other = false := by simp [allowed]

theorem absent_keeps (role : Role) (id payload : Nat) (action : Action) :
    step role id action payload none = none := rfl

#print axioms denied_keeps
#print axioms read_keeps
#print axioms nonowner_update
#print axioms unknown_default
#print axioms public_is_readable
#print axioms editor_owner_example
#print axioms admin_cannot_use_unknown
#print axioms absent_keeps
end Documents
