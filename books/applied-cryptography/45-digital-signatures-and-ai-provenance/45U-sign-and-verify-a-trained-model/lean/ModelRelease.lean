import Lean

namespace ModelRelease

structure Model where
  w₁ : Int
  w₂ : Int
  bias : Int
  deriving DecidableEq, Repr

structure Row where
  x₁ : Int
  x₂ : Int
  label : Int
  deriving DecidableEq, Repr

def score (m : Model) (x₁ x₂ : Int) : Int := m.w₁ * x₁ + m.w₂ * x₂ + m.bias

def predict (m : Model) (x₁ x₂ : Int) : Int :=
  if 0 ≤ score m x₁ x₂ then 1 else -1

def trainRow (m : Model) (r : Row) : Model :=
  if predict m r.x₁ r.x₂ = r.label then m
  else ⟨m.w₁ + r.label * r.x₁, m.w₂ + r.label * r.x₂, m.bias + r.label⟩

def epoch (rows : List Row) (m : Model) : Model := rows.foldl trainRow m

def fit (rows : List Row) : Nat → Model
  | 0 => ⟨0, 0, 0⟩
  | n + 1 => epoch rows (fit rows n)

def training : List Row := [⟨0, 0, -1⟩, ⟨0, 1, 1⟩, ⟨1, 0, 1⟩, ⟨1, 1, 1⟩]

theorem tie_at_zero (m : Model) (x₁ x₂ : Int) (h : score m x₁ x₂ = 0) :
    predict m x₁ x₂ = 1 := by simp [predict, h]

theorem correct_row_unchanged (m : Model) (r : Row)
    (h : predict m r.x₁ r.x₂ = r.label) : trainRow m r = m := by simp [trainRow, h]

theorem mistaken_row_bias (m : Model) (r : Row) (h : predict m r.x₁ r.x₂ ≠ r.label) :
    (trainRow m r).bias = m.bias + r.label := by simp [trainRow, h]

theorem epoch_fixed (rows : List Row) (m : Model)
    (h : ∀ r ∈ rows, predict m r.x₁ r.x₂ = r.label) : epoch rows m = m := by
  induction rows with
  | nil => rfl
  | cons r rs ih =>
    have head := h r (by simp)
    have tail : ∀ q ∈ rs, predict m q.x₁ q.x₂ = q.label := by
      intro q hq
      exact h q (by simp [hq])
    simpa [epoch, correct_row_unchanged m r head] using ih tail

theorem exercise1_trace :
    (List.range 5).map (fit training) =
      [⟨0, 0, 0⟩, ⟨0, 1, 0⟩, ⟨1, 1, 0⟩, ⟨1, 1, -1⟩, ⟨1, 1, -1⟩] := by decide

set_option maxRecDepth 4096 in
theorem exercise1_predictions :
    training.map (fun r => predict (fit training 4) r.x₁ r.x₂) = [-1, 1, 1, 1] := by decide

/-- Normalized JSON outcomes. The host parser checks UTF-8, the object fields and arity.
The constructors retain the integer/Boolean distinction at the schema boundary. -/
inductive Atom where
  | integer (value : Int)
  | boolean (value : Bool)
  | other

def coefficient : Atom → Option Int
  | .integer n => if -1000000 ≤ n ∧ n ≤ 1000000 then some n else none
  | _ => none

structure ParsedFields where
  expectedVersion : Bool
  weights : List Atom
  bias : Atom

def decodeFields (f : ParsedFields) : Option Model :=
  if f.expectedVersion then do
    let [a, b] := f.weights | none
    let w₁ ← coefficient a
    let w₂ ← coefficient b
    let bias ← coefficient f.bias
    pure ⟨w₁, w₂, bias⟩
  else none

theorem accepted_coefficient_bounds (a : Atom) (n : Int) (h : coefficient a = some n) :
    -1000000 ≤ n ∧ n ≤ 1000000 := by
  cases a with
  | integer k =>
    simp only [coefficient] at h
    split at h
    next hk =>
      cases h
      exact hk
    next => contradiction
  | boolean => contradiction
  | other => contradiction

theorem two_weights_required (f : ParsedFields) (hn : f.weights.length ≠ 2) :
    decodeFields f = none := by
  cases f with
  | mk version weights bias =>
    cases version <;> cases weights with
    | nil => rfl
    | cons a rest =>
      cases rest with
      | nil => rfl
      | cons b rest =>
        cases rest with
        | nil => exact False.elim (hn rfl)
        | cons c rest => rfl

def malformedBias : ParsedFields := ⟨true, [.integer 1, .integer 1], .boolean true⟩

theorem boolean_bias_rejected : decodeFields malformedBias = none := rfl

inductive Result where
  | badSize
  | badSignature
  | badSchema
  | accepted (model : Model)
  deriving DecidableEq, Repr

abbrev Bytes := List UInt8
abbrev Verify := Bytes → Bytes → Bytes → Bool
abbrev Decode := Bytes → Option Model

def preflight (payload signature key : Bytes) : Bool :=
  decide (payload.length ≤ 4096 ∧ signature.length = 64 ∧ key.length = 32)

/-- An oracle stands for the established library's Boolean outcome for the supplied bytes.
Arguments are trusted key, detached signature and exact payload, in that order. -/
def gate (verify : Verify) (decode : Decode) (payload signature key : Bytes) : Result :=
  if preflight payload signature key then
    if verify key signature payload then
      match decode payload with
      | none => .badSchema
      | some m => .accepted m
    else .badSignature
  else .badSize

theorem accepted_exact_inputs {verify : Verify} {decode : Decode}
    {payload signature key : Bytes} {model : Model}
    (h : gate verify decode payload signature key = .accepted model) :
    preflight payload signature key = true ∧ verify key signature payload = true ∧
      decode payload = some model := by
  unfold gate at h
  split at h
  next sizeOK =>
    split at h
    next verified =>
      split at h
      next => contradiction
      next decoded candidate decodedEq =>
        cases h
        exact ⟨sizeOK, verified, decodedEq⟩
    next => contradiction
  next => contradiction

theorem size_failure (verify : Verify) (decode : Decode) (payload signature key : Bytes)
    (h : preflight payload signature key = false) :
    gate verify decode payload signature key = .badSize := by simp [gate, h]

theorem exercise2_mutation (verify : Verify) (decode : Decode) (changed signature key : Bytes)
    (hs : preflight changed signature key = true)
    (hv : verify key signature changed = false) :
    gate verify decode changed signature key = .badSignature := by simp [gate, hs, hv]

theorem exercise3_signed_bad_schema (verify : Verify) (decode : Decode)
    (payload signature key : Bytes) (hs : preflight payload signature key = true)
    (hv : verify key signature payload = true) (hd : decode payload = decodeFields malformedBias) :
    gate verify decode payload signature key = .badSchema := by
  simp [gate, hs, hv, hd, boolean_bias_rejected]

theorem exercise4_key_policy (verify : Verify) (decode : Decode)
    (payload signature trusted unrelated : Bytes) (model : Model)
    (ht : preflight payload signature trusted = true)
    (hu : preflight payload signature unrelated = true)
    (hv : verify trusted signature payload = true)
    (hw : verify unrelated signature payload = false)
    (hd : decode payload = some model) :
    gate verify decode payload signature trusted = .accepted model ∧
      gate verify decode payload signature unrelated = .badSignature := by
  simp [gate, ht, hu, hv, hw, hd]

end ModelRelease
