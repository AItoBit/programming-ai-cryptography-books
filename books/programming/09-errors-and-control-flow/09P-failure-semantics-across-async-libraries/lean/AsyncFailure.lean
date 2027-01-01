namespace AsyncLab
inductive Event where
  | success | canceled | body | cleanup | aggregate
  deriving DecidableEq
structure View where
  result : Event
  kept : List Event
  pending : Bool
  deriving DecidableEq

def afterCleanup (result : Event) (failed keep : Bool) : View :=
  if failed then ⟨.cleanup, if keep then [result] else [], false⟩
  else ⟨result, [], false⟩

def preserved (group : Bool) : View :=
  if group then ⟨.aggregate,[.body,.cleanup],false⟩ else ⟨.body,[.cleanup],false⟩

def afterCancel (beforeDone independent : Bool) : View :=
  if beforeDone then ⟨.canceled,[],independent⟩ else ⟨.success,[],false⟩

theorem plainIdentity (result : Event) (keep : Bool) :
    (afterCleanup result false keep).result = result := rfl

theorem replacementDominates (result : Event) (keep : Bool) :
    (afterCleanup result true keep).result = .cleanup := rfl

theorem contextDifference :
    (afterCleanup .canceled true true).kept = [.canceled] ∧
    (afterCleanup .canceled true false).kept = [] := by decide

theorem bothErrorsRetained :
    preserved true = ⟨.aggregate,[.body,.cleanup],false⟩ ∧
    preserved false = ⟨.body,[.cleanup],false⟩ := by decide

theorem detachedRemainsPending (isIndependent : Bool) :
    (afterCancel true isIndependent).pending = isIndependent := rfl

theorem lateDoesNotCancel (isIndependent : Bool) :
    (afterCancel false isIndependent).result = .success := rfl

#print axioms plainIdentity
#print axioms replacementDominates
#print axioms contextDifference
#print axioms bothErrorsRetained
#print axioms detachedRemainsPending
#print axioms lateDoesNotCancel
end AsyncLab
