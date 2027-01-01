import Init

namespace Interop47

inductive Stage where
  | decapsulation
  | signature
  | lengthControl
  | contextControl
  deriving DecidableEq

structure Verdict where
  stage : Stage
  source : Bool
  openssl : Bool
  java : Bool

def agreesWithExpected (v : Verdict) : Bool :=
  v.openssl == v.source && v.java == v.source

theorem matchIff (v : Verdict) :
    agreesWithExpected v = true ↔ v.openssl = v.source ∧ v.java = v.source := by
  simp [agreesWithExpected, Bool.and_eq_true]

theorem matchingImpliesAgreement (v : Verdict) (h : agreesWithExpected v = true) :
    v.openssl = v.java := by
  obtain ⟨a, b⟩ := (matchIff v).mp h
  exact a.trans b.symm

theorem agreementIsNotCorrectness :
    (⟨Stage.signature, true, false, false⟩ : Verdict).openssl =
      (⟨Stage.signature, true, false, false⟩ : Verdict).java ∧
    agreesWithExpected ⟨.signature, true, false, false⟩ = false := by decide

def decapsulationShape (dk cipher secret : Nat) : Bool :=
  decide (dk = 2400 ∧ cipher = 1088 ∧ secret = 32)

theorem correctShape : decapsulationShape 2400 1088 32 = true := by decide
theorem truncatedShape : decapsulationShape 2400 1087 32 = false := by decide

def derLengthOctets (n : Nat) : Nat :=
  if n < 128 then 1 else if n < 256 then 2 else if n < 65536 then 3 else 0

theorem derLengthBoundary :
    derLengthOctets 127 = 1 ∧ derLengthOctets 128 = 2 ∧ derLengthOctets 2400 = 3 := by
  decide

def stagedCount (s : Stage) (rows : List Verdict) : Nat :=
  (rows.filter fun row => decide (row.stage = s) && agreesWithExpected row).length

theorem stagedAppend (s : Stage) (xs ys : List Verdict) :
    stagedCount s (xs ++ ys) = stagedCount s xs + stagedCount s ys := by
  simp [stagedCount]

theorem controlDoesNotInflate (cells : List Verdict) :
    stagedCount .decapsulation (cells ++ [⟨.lengthControl, true, true, true⟩]) =
      stagedCount .decapsulation cells := by
  rw [stagedAppend]
  rfl

#print axioms matchIff
#print axioms matchingImpliesAgreement
#print axioms agreementIsNotCorrectness
#print axioms correctShape
#print axioms truncatedShape
#print axioms derLengthBoundary
#print axioms stagedAppend
#print axioms controlDoesNotInflate

end Interop47
