namespace ApiEvolution

inductive Round where
  | down | up
  deriving DecidableEq, Repr

def scaled (cents percent : Nat) : Nat := cents * (100 - percent)

def quotient (mode : Round) (n : Nat) : Nat :=
  match mode with
  | .down => n / 100
  | .up => (n + 99) / 100

theorem adjacentValues (n : Nat) :
    quotient .down n ≤ quotient .up n ∧ quotient .up n ≤ quotient .down n + 1 := by
  simp only [quotient]
  omega

theorem exactAgreement (n : Nat) (exact : n % 100 = 0) :
    quotient .up n = quotient .down n := by
  simp only [quotient]
  omega

theorem remainderChanges (n : Nat) (inexact : n % 100 ≠ 0) :
    quotient .up n = quotient .down n + 1 := by
  simp only [quotient]
  omega

theorem fitsSigned32 (cents percent : Nat) (h : cents ≤ 1000000) :
    scaled cents percent + 99 < 2^31 := by
  have p : cents * (100-percent) ≤ 1000000 * 100 :=
    Nat.mul_le_mul h (Nat.sub_le _ _)
  unfold scaled
  omega

structure Input where
  cents : Int
  percent : Int
  deriving DecidableEq, Repr

def permitted (x : Input) : Bool :=
  decide (0 ≤ x.cents ∧ x.cents ≤ 1000000 ∧ 0 ≤ x.percent ∧ x.percent ≤ 100)

inductive Result where
  | amount (cents : Nat)
  | domainError
  | missingCallShape
  deriving DecidableEq, Repr

def run (x : Input) (mode : Round) : Result :=
  if permitted x then .amount (quotient mode (scaled x.cents.toNat x.percent.toNat))
  else .domainError

inductive Release where
  | v1 | v2 | v3 | bridge
  deriving DecidableEq, Repr

def legacyQuote (release : Release) (x : Input) : Result :=
  match release with
  | .v1 => run x .down
  | .v2 => run x .up
  | .v3 => .missingCallShape
  | .bridge => run x .down

def explicitQuote (release : Release) (x : Input) (mode : Round) : Result :=
  match release with
  | .v1 | .v2 => .missingCallShape
  | .v3 | .bridge => run x mode

theorem bridgePreservesLegacy (x : Input) : legacyQuote .bridge x = legacyQuote .v1 x := rfl

theorem bridgePreservesExplicit (x : Input) (rounding : Round) :
    explicitQuote .bridge x rounding = explicitQuote .v3 x rounding := rfl

theorem exerciseRounding :
    legacyQuote .v1 ⟨199,25⟩ = .amount 149 ∧
    legacyQuote .v2 ⟨199,25⟩ = .amount 150 ∧
    legacyQuote .v1 ⟨200,25⟩ = legacyQuote .v2 ⟨200,25⟩ := by decide

theorem exerciseRequiredPolicy (x : Input) : legacyQuote .v3 x = .missingCallShape := rfl

theorem exerciseBoundaries :
    legacyQuote .bridge ⟨-1,20⟩ = .domainError ∧
    legacyQuote .bridge ⟨1000001,0⟩ = .domainError ∧
    explicitQuote .v3 ⟨10,101⟩ .up = .domainError ∧
    legacyQuote .bridge ⟨1000000,0⟩ = .amount 1000000 := by decide

#print axioms adjacentValues
#print axioms exactAgreement
#print axioms remainderChanges
#print axioms fitsSigned32
#print axioms bridgePreservesLegacy
#print axioms bridgePreservesExplicit
#print axioms exerciseRounding
#print axioms exerciseRequiredPolicy
#print axioms exerciseBoundaries
end ApiEvolution
