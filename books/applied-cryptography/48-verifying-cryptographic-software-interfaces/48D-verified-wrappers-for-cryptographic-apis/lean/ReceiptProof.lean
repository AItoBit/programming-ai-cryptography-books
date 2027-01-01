import Init

namespace VerifiedWrapper48

abbrev Bytes := List UInt8
abbrev Backend := Bytes → Bytes → Bytes → Bool

structure Config where
  key : Bytes

structure Receipt where
  key : Bytes
  message : Bytes
  signature : Bytes
  deriving DecidableEq

def issue (verify : Backend) (cfg : Config) (message signature : Bytes) : Option Receipt :=
  if signature.length = 64 then
    if verify cfg.key message signature = true then
      some ⟨cfg.key, message, signature⟩
    else none
  else none

def bytesFor (r : Receipt) (required : Config) : Option Bytes :=
  if r.key = required.key then some r.message else none

theorem exactIssuance (verify : Backend) (cfg : Config) (m s : Bytes) (r : Receipt) :
    issue verify cfg m s = some r ↔
    s.length = 64 ∧ verify cfg.key m s = true ∧ r = ⟨cfg.key, m, s⟩ := by
  by_cases hs : s.length = 64
  · by_cases hv : verify cfg.key m s = true
    · simp [issue, hs, hv, eq_comm]
    · simp [issue, hs, hv]
  · simp [issue, hs]

theorem malformedReject (verify : Backend) (cfg : Config) (m s : Bytes)
    (hlen : s.length ≠ 64) : issue verify cfg m s = none := by
  simp [issue, hlen]

theorem backendReject (verify : Backend) (cfg : Config) (m s : Bytes)
    (h : verify cfg.key m s = false) : issue verify cfg m s = none := by
  simp [issue, h]

theorem acceptedBytes (verify : Backend) (cfg : Config) (m s : Bytes) (r : Receipt)
    (ok : issue verify cfg m s = some r) :
    r.message = m ∧ r.key = cfg.key ∧ r.signature = s := by
  obtain ⟨_, _, h⟩ := (exactIssuance verify cfg m s r).mp ok
  subst r
  exact ⟨rfl, rfl, rfl⟩

def RelationContract (verify : Backend) (checked : Bytes → Bytes → Bytes → Prop) : Prop :=
  ∀ k m s, verify k m s = true → checked k m s

theorem conditionalSoundness (verify : Backend) (checked : Bytes → Bytes → Bytes → Prop)
    (contract : RelationContract verify checked) (cfg : Config) (m s : Bytes) (r : Receipt)
    (ok : issue verify cfg m s = some r) : checked r.key r.message r.signature := by
  obtain ⟨_, hcheck, hr⟩ := (exactIssuance verify cfg m s r).mp ok
  subst r
  exact contract cfg.key m s hcheck

theorem onlyBoundKey (r : Receipt) (required : Config) (delivered : Bytes) :
    bytesFor r required = some delivered ↔ r.key = required.key ∧ delivered = r.message := by
  by_cases key : r.key = required.key
  · simp [bytesFor, key, eq_comm]
  · simp [bytesFor, key]

theorem rejectDifferentKey (r : Receipt) (required : Config) (other : r.key ≠ required.key) :
    bytesFor r required = none := by
  simp [bytesFor, other]

theorem exactDelivery (verify : Backend) (cfg required : Config) (m s output : Bytes)
    (h : (issue verify cfg m s).bind (fun r => bytesFor r required) = some output) :
    output = m ∧ cfg.key = required.key ∧ verify required.key output s = true := by
  cases found : issue verify cfg m s with
  | none => simp [found] at h
  | some r =>
    rw [found] at h
    change bytesFor r required = some output at h
    obtain ⟨_, ok, hr⟩ := (exactIssuance verify cfg m s r).mp found
    obtain ⟨kr, mr⟩ := (onlyBoundKey r required output).mp h
    subst r
    subst output
    exact ⟨rfl, kr, kr ▸ ok⟩

def sampleSignature : Bytes := List.replicate 64 0

def fixtureBackend (k m s : Bytes) : Bool :=
  decide (k = [3] ∧ m = [114] ∧ s = sampleSignature)

theorem acceptsFixture :
    issue fixtureBackend ⟨[3]⟩ [114] sampleSignature = some ⟨[3], [114], sampleSignature⟩ := by
  decide

theorem editedFixtureRejected :
    issue fixtureBackend ⟨[3]⟩ [82] sampleSignature = none := by decide

theorem wrongKeyFixtureRejected :
    issue fixtureBackend ⟨[9]⟩ [114] sampleSignature = none := by decide

theorem lengthGateFixture :
    issue (fun _ _ _ => true) ⟨[3]⟩ [114] [0] = none := by decide

theorem policyFixture :
    (issue fixtureBackend ⟨[3]⟩ [114] sampleSignature).bind (fun r => bytesFor r ⟨[9]⟩) =
      none := by decide

#print axioms exactIssuance
#print axioms malformedReject
#print axioms backendReject
#print axioms acceptedBytes
#print axioms conditionalSoundness
#print axioms onlyBoundKey
#print axioms rejectDifferentKey
#print axioms exactDelivery
#print axioms acceptsFixture
#print axioms editedFixtureRejected
#print axioms wrongKeyFixtureRejected
#print axioms lengthGateFixture
#print axioms policyFixture

end VerifiedWrapper48
