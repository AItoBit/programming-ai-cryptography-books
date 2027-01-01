import Init

namespace PocketCalculator

inductive Token where
  | number (n : Nat)
  | plus | times | openP | closeP
  deriving DecidableEq

inductive Expr where
  | lit (n : Nat)
  | add (a b : Expr)
  | mul (a b : Expr)
  deriving DecidableEq

def evaluate : Expr → Nat
  | .lit n => n
  | .add a b => evaluate a + evaluate b
  | .mul a b => evaluate a * evaluate b

abbrev Result := Option (Expr × List Token)

mutual
def expression : Nat → List Token → Result
  | 0, _ => none
  | f+1, ts => do
      let (l, r) ← term f ts
      expressionTail f l r

def expressionTail : Nat → Expr → List Token → Result
  | 0, _, _ => none
  | f+1, acc, .plus :: ts => do
      let (l, r) ← term f ts
      expressionTail f (.add acc l) r
  | _+1, acc, ts => some (acc, ts)

def term : Nat → List Token → Result
  | 0, _ => none
  | f+1, ts => do
      let (l, r) ← factor f ts
      termTail f l r

def termTail : Nat → Expr → List Token → Result
  | 0, _, _ => none
  | f+1, acc, .times :: ts => do
      let (l, r) ← factor f ts
      termTail f (.mul acc l) r
  | _+1, acc, ts => some (acc, ts)

def factor : Nat → List Token → Result
  | 0, _ => none
  | _+1, .number n :: ts => some (.lit n,ts)
  | f+1, .openP :: ts => do
      let (a,r) ← expression f ts
      match r with
      | .closeP :: rest => some (a,rest)
      | _ => none
  | _+1, _ => none
end

def parse (ts : List Token) : Option Expr :=
  match expression (4*ts.length+8) ts with
  | some (t,[]) => some t
  | _ => none

theorem sumValue (a b : Expr) :
    evaluate (.add a b) = evaluate a + evaluate b := rfl

theorem productValue (a b : Expr) :
    evaluate (.mul a b) = evaluate a * evaluate b := rfl

theorem singleLiteral (n : Nat) : parse [.number n] = some (.lit n) := rfl

theorem precedence :
    parse [.number 2,.plus,.number 3,.times,.number 4] =
      some (.add (.lit 2) (.mul (.lit 3) (.lit 4))) ∧
    (parse [.number 2,.plus,.number 3,.times,.number 4]).map evaluate = some 14 := by decide

theorem parentheses :
    parse [.openP,.number 2,.plus,.number 3,.closeP,.times,.number 4] =
      some (.mul (.add (.lit 2) (.lit 3)) (.lit 4)) ∧
    (parse [.openP,.number 2,.plus,.number 3,.closeP,.times,.number 4]).map evaluate = some 20 := by decide

theorem leftAssociation :
    parse [.number 1,.plus,.number 2,.plus,.number 3] =
      some (.add (.add (.lit 1) (.lit 2)) (.lit 3)) := by decide

theorem rejectIncomplete :
    parse [.openP,.number 1,.plus,.number 2] = none ∧
    parse [.number 2,.plus,.times,.number 3] = none ∧
    parse [.number 2,.closeP] = none ∧ parse [] = none := by decide

theorem groupingExamples :
    (parse [.number 2,.times,.openP,.number 3,.plus,.number 4,.times,.number 5,.closeP]).map evaluate = some 46 ∧
    (parse [.number 0,.times,.number 999999999]).map evaluate = some 0 := by decide

#print axioms sumValue
#print axioms productValue
#print axioms singleLiteral
#print axioms precedence
#print axioms parentheses
#print axioms leftAssociation
#print axioms rejectIncomplete
#print axioms groupingExamples
end PocketCalculator
