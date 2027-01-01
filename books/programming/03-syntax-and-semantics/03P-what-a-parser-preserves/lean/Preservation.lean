import Lean.Elab.Tactic.Omega

namespace ParserPreservation

inductive Kind where
  | atom | add | openParen | closeParen | white | comment | bad
  deriving DecidableEq, Repr

structure Span where
  lo : Nat
  hi : Nat
  deriving DecidableEq, Repr

structure Token where
  kind : Kind
  span : Span
  deriving DecidableEq, Repr

def Span.valid (s : Span) : Prop := s.lo ≤ s.hi
def Span.inside (child parent : Span) : Prop := parent.lo ≤ child.lo ∧ child.hi ≤ parent.hi
def ordered (l r : Span) : Prop := l.hi ≤ r.lo
def join (l r : Span) : Span := ⟨l.lo,r.hi⟩

theorem withinTrans {a b c : Span} (h : a.inside b) (k : b.inside c) :
    a.inside c := by
  simp only [Span.inside] at *
  omega

theorem bridge {l m r : Span} (h : ordered l m) (v : m.valid) (k : ordered m r) :
    ordered l r := by
  simp only [ordered, Span.valid] at *
  omega

theorem joinBounds {l r : Span} (vl : l.valid) (vr : r.valid) (order : ordered l r) :
    (join l r).valid ∧ l.inside (join l r) ∧ r.inside (join l r) := by
  simp only [Span.valid, Span.inside, ordered, join] at *
  omega

theorem middleInside {l m r : Span} (vl : l.valid) (vr : r.valid)
    (left : ordered l m) (right : ordered m r) : m.inside (join l r) := by
  simp only [Span.valid, Span.inside, ordered, join] at *
  omega

def keep (t : Token) : Bool :=
  t.kind != .white && t.kind != .comment

def significant (ts : List Token) : List Token := ts.filter keep

theorem projectionAppend (left right : List Token) :
    significant (left ++ right) = significant left ++ significant right := by
  simp [significant]

theorem transparentTrivia (left right trivia : List Token) (none : significant trivia = []) :
    significant (left ++ trivia ++ right) = significant (left ++ right) := by
  simp only [projectionAppend, none, List.append_nil]

inductive Tree where
  | leaf (s : Span)
  | group (l : Span) (inner : Tree) (r : Span)
  | plus (left : Tree) (op : Span) (right : Tree)
  deriving DecidableEq, Repr

def Tree.span : Tree → Span
  | .leaf s => s
  | .group l _ r => join l r
  | .plus l _ r => join l.span r.span

def Tree.tokens : Tree → List Token
  | .leaf s => [⟨.atom,s⟩]
  | .group l inner r => ⟨.openParen,l⟩ :: inner.tokens ++ [⟨.closeParen,r⟩]
  | .plus l op r => l.tokens ++ [⟨.add,op⟩] ++ r.tokens

def Tree.wellPlaced : Tree → Prop
  | .leaf s => s.valid
  | .group l inner r =>
    l.valid ∧ r.valid ∧ ordered l inner.span ∧ ordered inner.span r ∧ inner.wellPlaced
  | .plus l op r =>
    op.valid ∧ ordered l.span op ∧ ordered op r.span ∧ l.wellPlaced ∧ r.wellPlaced

theorem spanValid (t : Tree) (placed : t.wellPlaced) : t.span.valid := by
  induction t with
  | leaf s => exact placed
  | group l m r ih =>
    obtain ⟨vl,vr,hl,hr,vm⟩ := placed
    exact (joinBounds vl vr (bridge hl (ih vm) hr)).1
  | plus l op r il ir =>
    obtain ⟨vo,hl,hr,vl,vr⟩ := placed
    exact (joinBounds (il vl) (ir vr) (bridge hl vo hr)).1

theorem tokenInside (t : Tree) (placed : t.wellPlaced) :
    ∀ token ∈ t.tokens, token.span.inside t.span := by
  induction t with
  | leaf s =>
    intro token member
    simp only [Tree.tokens,List.mem_singleton] at member
    subst token
    exact ⟨Nat.le_refl _,Nat.le_refl _⟩
  | group l m r ih =>
    obtain ⟨vl,vr,hl,hr,vm⟩ := placed
    have bounds := joinBounds vl vr (bridge hl (spanValid m vm) hr)
    intro token member
    simp only [Tree.tokens,List.mem_cons,List.mem_append,List.mem_singleton,List.not_mem_nil,or_false] at member
    rcases member with (eq | inner) | eq
    · subst token
      exact bounds.2.1
    · exact withinTrans (ih vm token inner) (middleInside vl vr hl hr)
    · subst token
      exact bounds.2.2
  | plus l op r il ir =>
    obtain ⟨vo,hl,hr,vl,vr⟩ := placed
    have bounds := joinBounds (spanValid l vl) (spanValid r vr) (bridge hl vo hr)
    intro token member
    simp only [Tree.tokens,List.mem_cons,List.mem_append,List.mem_singleton,List.not_mem_nil,or_false] at member
    rcases member with (left | eq) | right
    · exact withinTrans (il vl token left) bounds.2.1
    · subst token
      exact middleInside (spanValid l vl) (spanValid r vr) hl hr
    · exact withinTrans (ir vr token right) bounds.2.2

structure State where
  depth : Nat := 0
  needFactor : Bool := true
  deriving DecidableEq, Repr

inductive Outcome where
  | accepting | incomplete (atByte : Nat) | unexpected (atByte : Nat) | limit (atByte : Nat)
  deriving DecidableEq, Repr

def shift (s : State) (t : Token) : Option State :=
  match s.needFactor, t.kind with
  | true, .atom => some ⟨s.depth,false⟩
  | true, .openParen => some ⟨s.depth+1,true⟩
  | false, .add => some ⟨s.depth,true⟩
  | false, .closeParen =>
    if s.depth = 0 then none else some ⟨s.depth-1,false⟩
  | _, _ => none

def inspect (endByte : Nat) : State → List Token → Outcome
  | s, [] => if s.depth = 0 && !s.needFactor then .accepting else .incomplete endByte
  | s, x::xs =>
    match shift s x with
    | some next => inspect endByte next xs
    | none => .unexpected x.span.lo

def diagnose (endByte : Nat) (ts : List Token) : Outcome :=
  let selected := significant ts
  match selected[64]? with
  | some firstExcess => .limit firstExcess.span.lo
  | none => inspect endByte {} selected

theorem reportTransparent (e : Nat) (left right trivia : List Token)
    (none : significant trivia = []) :
    diagnose e (left ++ trivia ++ right) = diagnose e (left ++ right) := by
  unfold diagnose
  rw [transparentTrivia left right trivia none]

theorem guardNeedsOperand (s : State) (op : Span) (tail : List Token) (e : Nat)
    (needs : s.needFactor = true) :
    inspect e s (⟨.add,op⟩ :: tail) = .unexpected op.lo := by
  simp [inspect,shift,needs]

theorem danglingPlus (e : Nat) (left op : Span) :
    diagnose e [⟨.atom,left⟩,⟨.add,op⟩] = .incomplete e := by rfl

def fixture : Tree := .plus (.leaf ⟨0,1⟩) ⟨2,3⟩ (.group ⟨4,5⟩ (.leaf ⟨10,11⟩) ⟨11,12⟩)
def withTrivia : List Token := [
  ⟨.atom,⟨0,1⟩⟩,⟨.white,⟨1,2⟩⟩,⟨.add,⟨2,3⟩⟩,⟨.white,⟨3,4⟩⟩,
  ⟨.openParen,⟨4,5⟩⟩,⟨.comment,⟨5,8⟩⟩,⟨.white,⟨8,10⟩⟩,
  ⟨.atom,⟨10,11⟩⟩,⟨.closeParen,⟨11,12⟩⟩]

theorem triviaExercise : significant withTrivia = fixture.tokens ∧ fixture.span = ⟨0,12⟩ := by
  decide

theorem groupingExercise :
    Tree.span (.plus (.plus (.leaf ⟨0,1⟩) ⟨1,2⟩ (.leaf ⟨2,3⟩)) ⟨3,4⟩ (.leaf ⟨4,5⟩)) = ⟨0,5⟩ ∧
    Tree.span (.plus (.leaf ⟨0,1⟩) ⟨1,2⟩ (.group ⟨2,3⟩
      (.plus (.leaf ⟨3,4⟩) ⟨4,5⟩ (.leaf ⟨5,6⟩)) ⟨6,7⟩)) = ⟨0,7⟩ := by decide

theorem recoveryExercise :
    diagnose 6 [⟨.openParen,⟨0,1⟩⟩,⟨.atom,⟨1,2⟩⟩,⟨.add,⟨3,4⟩⟩,⟨.atom,⟨5,6⟩⟩] = .incomplete 6 ∧
    diagnose 7 [⟨.openParen,⟨0,1⟩⟩,⟨.atom,⟨1,2⟩⟩,⟨.add,⟨3,4⟩⟩,⟨.atom,⟨5,6⟩⟩,
      ⟨.closeParen,⟨6,7⟩⟩] = .accepting ∧
    diagnose 4 [⟨.atom,⟨0,1⟩⟩,⟨.add,⟨1,2⟩⟩,⟨.add,⟨2,3⟩⟩,⟨.atom,⟨3,4⟩⟩] = .unexpected 2 := by decide

def Tree.isFactor : Tree → Bool
  | .leaf _ | .group _ _ _ => true
  | .plus _ _ _ => false

def Tree.grammar : Tree → Prop
  | .leaf _ => True
  | .group _ inner _ => inner.grammar
  | .plus left _ right => left.grammar ∧ right.grammar ∧ right.isFactor = true

inductive Derivation : Bool → List Token → Prop
  | atom : Derivation true [⟨.atom,s⟩]
  | group : Derivation false inner →
    Derivation true (⟨.openParen,l⟩ :: inner ++ [⟨.closeParen,r⟩])
  | promote : Derivation true f → Derivation false f
  | plus : Derivation false l → Derivation true r →
    Derivation false (l ++ [⟨.add,op⟩] ++ r)

theorem asExpression (h : Derivation factor tokens) : Derivation false tokens := by
  cases factor
  · exact h
  · exact .promote h

theorem treeDerivation (t : Tree) (grammar : t.grammar) : Derivation t.isFactor t.tokens := by
  induction t with
  | leaf => exact .atom
  | group _ _ _ ih => exact .group (asExpression (ih grammar))
  | plus left op right il ir =>
    rcases grammar with ⟨leftGrammar,rightGrammar,factor⟩
    have rightProof := ir rightGrammar
    rw [factor] at rightProof
    exact .plus (asExpression (il leftGrammar)) rightProof

theorem derivationTree (h : Derivation factor tokens) :
    ∃ t : Tree, t.grammar ∧ t.tokens = tokens ∧ (factor = true → t.isFactor = true) := by
  induction h with
  | @atom s => exact ⟨.leaf s, trivial,rfl,fun _ => rfl⟩
  | @group inner l r h ih =>
    obtain ⟨t,g,eq,_⟩ := ih
    exact ⟨.group l t r,g,by simp [Tree.tokens,eq],fun _ => rfl⟩
  | promote _ ih =>
    obtain ⟨t,g,eq,_⟩ := ih
    exact ⟨t,g,eq,by simp⟩
  | @plus l r op _ _ il ir =>
    obtain ⟨tl,gl,el,_⟩ := il
    obtain ⟨tr,gr,er,f⟩ := ir
    exact ⟨.plus tl op tr,⟨gl,gr,f rfl⟩,by simp [Tree.tokens,el,er],by simp⟩

theorem chartSpecification (tokens : List Token) :
    Derivation false tokens ↔ ∃ t : Tree, t.grammar ∧ t.tokens = tokens := by
  constructor
  · intro h
    obtain ⟨t,g,e,_⟩ := derivationTree h
    exact ⟨t,g,e⟩
  · intro ⟨t,g,e⟩
    rw [← e]
    exact asExpression (treeDerivation t g)

#print axioms asExpression
#print axioms treeDerivation
#print axioms derivationTree
#print axioms chartSpecification
#print axioms withinTrans
#print axioms bridge
#print axioms joinBounds
#print axioms middleInside
#print axioms projectionAppend
#print axioms transparentTrivia
#print axioms spanValid
#print axioms tokenInside
#print axioms reportTransparent
#print axioms guardNeedsOperand
#print axioms danglingPlus
#print axioms triviaExercise
#print axioms groupingExercise
#print axioms recoveryExercise

end ParserPreservation

