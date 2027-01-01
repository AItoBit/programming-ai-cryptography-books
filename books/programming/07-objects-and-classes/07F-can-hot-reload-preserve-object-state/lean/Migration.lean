namespace EditorMigration

structure Label where
  title : String
  subtitle : String
  deriving DecidableEq, Repr

def goodComponent (part : String) : Bool := !part.isEmpty && !(part.toList.contains '|')

def decode : List String → Option Label
  | [a,b] => if goodComponent a && goodComponent b then some ⟨a,b⟩ else none
  | _ => none

def tokens (label : Label) : List String := [label.title,label.subtitle]

theorem decodeTokens (label : Label)
    (title : goodComponent label.title = true)
    (subtitle : goodComponent label.subtitle = true) :
    decode (tokens label) = some label := by
  cases label
  simp [decode, tokens, title, subtitle]

structure Entry (Payload : Type) where
  key : Nat
  revision : Nat
  fields : Payload
  deriving DecidableEq, Repr

def metadata {A : Type} (entry : Entry A) : Nat × Nat := (entry.key,entry.revision)

def upgrade (before : Entry (List String)) : Option (Entry Label) :=
  match decode before.fields with
  | none => none
  | some fields => some ⟨before.key,before.revision,fields⟩

theorem upgradeMetadata (before : Entry (List String)) (after : Entry Label)
    (success : upgrade before = some after) : metadata after = metadata before := by
  unfold upgrade at success
  cases decoded : decode before.fields with
  | none => simp [decoded] at success
  | some contents =>
    simp [decoded] at success
    subst after
    rfl

def upgradeAll : List (Entry (List String)) → Option (List (Entry Label))
  | [] => some []
  | a :: previous =>
    match upgrade a, upgradeAll previous with
    | some b, some current => some (b :: current)
    | _, _ => none

theorem upgradeSequenceMetadata
    (before : List (Entry (List String))) (after : List (Entry Label))
    (success : upgradeAll before = some after) :
    after.map metadata = before.map metadata := by
  induction before generalizing after with
  | nil =>
    have equal : [] = after := by simpa [upgradeAll] using success
    subst after
    rfl
  | cons head rest ih =>
    cases first : upgrade head with
    | none => simp [upgradeAll,first] at success
    | some changed =>
      cases remaining : upgradeAll rest with
      | none => simp [upgradeAll,first,remaining] at success
      | some tail =>
        have equivalent : changed :: tail = after := by
          simpa [upgradeAll,first,remaining] using success
        subst after
        simp only [List.map_cons,upgradeMetadata head changed first,ih tail remaining]

inductive Failure where
  | invalidNote | invalidEdit | stale | missing | duplicate | revisionLimit
  deriving DecidableEq, Repr

def revisionLimit : Nat := 2147483647

def validateTargets (docs : List (Nat × Nat)) (writing : Bool) :
    List (Nat × Nat) → List Nat → Option Failure
  | [], _ => none
  | edit :: rest, seen =>
    match docs.find? (fun note => note.1 == edit.1) with
    | none => some .missing
    | some note =>
      if note.2 != edit.2 then some .stale
      else if seen.contains edit.1 then some .duplicate
      else if writing && note.2 == revisionLimit then some .revisionLimit
      else validateTargets docs writing rest (edit.1 :: seen)

def checkTargets {A : Type} (docs : List (Entry A)) (writing : Bool)
    (edits : List (Entry A)) (seen : List Nat) : Option Failure :=
  validateTargets (docs.map metadata) writing (edits.map metadata) seen

structure World (A : Type) where
  notes : List (Entry A)
  pending : List (Entry A)
  deriving DecidableEq, Repr

def reload (old : World (List String)) : Except Failure (World Label) :=
  match upgradeAll old.notes with
  | none => .error .invalidNote
  | some docs =>
    match checkTargets old.notes false old.pending [] with
    | some reason => .error reason
    | none =>
      match upgradeAll old.pending with
      | none => .error .invalidEdit
      | some edits => .ok ⟨docs,edits⟩

theorem reloadPreservesMetadata (old : World (List String)) (new : World Label)
    (success : reload old = .ok new) :
    new.notes.map metadata = old.notes.map metadata ∧
    new.pending.map metadata = old.pending.map metadata := by
  unfold reload at success
  cases notes : upgradeAll old.notes with
  | none => simp [notes] at success
  | some transformed =>
    cases check : checkTargets old.notes false old.pending [] with
    | some reason => simp [notes,check] at success
    | none =>
      cases edits : upgradeAll old.pending with
      | none => simp [notes,check,edits] at success
      | some updated =>
        have same : World.mk transformed updated = new := by simpa [notes,check,edits] using success
        subst new
        exact ⟨upgradeSequenceMetadata _ _ notes,upgradeSequenceMetadata _ _ edits⟩

theorem applicabilityPreserved (old : World (List String)) (new : World Label)
    (success : reload old = .ok new) (writing : Bool) :
    checkTargets new.notes writing new.pending [] = checkTargets old.notes writing old.pending [] := by
  have invariant := reloadPreservesMetadata old new success
  simp only [checkTargets, invariant.1, invariant.2]

def applyOne {A : Type} (base draft : Entry A) : Entry A :=
  {base with revision := base.revision + 1, fields := draft.fields}

theorem applyUpgradeCommute (old edit : Entry (List String)) (note draft : Entry Label)
    (n : upgrade old = some note) (e : upgrade edit = some draft) :
    upgrade (applyOne old edit) = some (applyOne note draft) := by
  unfold upgrade at n e ⊢
  cases oldFields : decode old.fields with
  | none => simp [oldFields] at n
  | some earlier =>
    cases editFields : decode edit.fields with
    | none => simp [editFields] at e
    | some later =>
      simp [oldFields] at n
      simp [editFields] at e
      subst note
      subst draft
      simp [applyOne,editFields]

def applyQueued (world : World Label) : Except Failure (World Label) :=
  match checkTargets world.notes true world.pending [] with
  | some reason => .error reason
  | none => .ok ⟨world.notes.map (fun note =>
      match world.pending.find? (fun edit => edit.key == note.key) with
      | none => note
      | some edit => applyOne note edit), []⟩

def afterFailure {A : Type} (state : World A) (candidate : Except Failure (World A)) : World A :=
  match candidate with
  | .error _ => state
  | .ok next => next

theorem rejectedState (state : World Label) (reason : Failure)
    (fail : applyQueued state = .error reason) : afterFailure state (applyQueued state) = state := by
  rw [fail]
  rfl

def before : World (List String) := ⟨[⟨1,4,["menu","blue"]⟩], [⟨1,4,["menu","green"]⟩]⟩
def upgraded : World Label := ⟨[⟨1,4,⟨"menu","blue"⟩⟩], [⟨1,4,⟨"menu","green"⟩⟩]⟩

theorem exerciseSuccessful :
    reload before = .ok upgraded ∧
    applyQueued upgraded = .ok ⟨[⟨1,5,⟨"menu","green"⟩⟩], []⟩ := ⟨rfl,rfl⟩

theorem exerciseAmbiguous :
    reload ⟨before.notes ++ [⟨2,1,["ambiguous","","label"]⟩], before.pending⟩ =
      .error .invalidNote ∧
    reload ⟨before.notes,[⟨1,4,["","bad"]⟩]⟩ = .error .invalidEdit := ⟨rfl,rfl⟩

def competing : World Label :=
  ⟨[⟨1,4,⟨"menu","blue"⟩⟩,⟨2,5,⟨"caption","white"⟩⟩],
   [⟨1,4,⟨"menu","green"⟩⟩,⟨2,4,⟨"caption","olive"⟩⟩]⟩

theorem exerciseConflicts :
    applyQueued competing = .error .stale ∧ afterFailure competing (applyQueued competing) = competing ∧
    reload ⟨before.notes,[⟨2,4,["menu","green"]⟩]⟩ = .error .missing ∧
    reload ⟨before.notes,before.pending ++ before.pending⟩ = .error .duplicate ∧
    applyQueued ⟨[⟨1,revisionLimit,⟨"menu","blue"⟩⟩],
                 [⟨1,revisionLimit,⟨"menu","green"⟩⟩]⟩ = .error .revisionLimit := ⟨rfl,rfl,rfl,rfl,rfl⟩

structure HandleObservation where
  key : Nat
  allocation : Nat
  deriving DecidableEq, Repr

theorem exerciseReplacement :
    ∃ prior replacement : HandleObservation,
      prior.key = replacement.key ∧ prior.allocation ≠ replacement.allocation :=
  ⟨⟨1,40⟩,⟨1,41⟩,rfl,by decide⟩

#print axioms exerciseReplacement
#print axioms decodeTokens
#print axioms upgradeMetadata
#print axioms upgradeSequenceMetadata
#print axioms reloadPreservesMetadata
#print axioms applicabilityPreserved
#print axioms applyUpgradeCommute
#print axioms rejectedState
#print axioms exerciseSuccessful
#print axioms exerciseAmbiguous
#print axioms exerciseConflicts
end EditorMigration
