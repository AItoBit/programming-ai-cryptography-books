import Init

namespace LocalTLS47

inductive Group where
  | x25519
  | hybrid
  deriving DecidableEq, Repr

def registryID : Group → Nat
  | .x25519 => 29
  | .hybrid => 4588

def common (client server : List Group) : List Group :=
  client.filter (fun group => decide (group ∈ server))

theorem commonMember (client server : List Group) (g : Group) :
    g ∈ common client server ↔ g ∈ client ∧ g ∈ server := by
  simp [common]

theorem singletonIncompatible : common [.x25519] [.hybrid] = [] := by decide

theorem registryDistinct : registryID .hybrid ≠ registryID .x25519 := by decide

structure Evidence where
  handshake : Bool
  tls13 : Bool
  chain : Bool
  hostname : Bool
  group : Group
  resumed : Bool

def passes (e : Evidence) : Bool :=
  e.handshake && e.tls13 && e.chain && e.hostname && decide (e.group = .hybrid) && !e.resumed

theorem acceptanceCriteria (e : Evidence) :
    passes e = true ↔ e.handshake = true ∧ e.tls13 = true ∧
      e.chain = true ∧ e.hostname = true ∧ e.group = .hybrid ∧ e.resumed = false := by
  simp [passes, Bool.and_eq_true, and_assoc]

theorem noHostname (e : Evidence) (h : e.hostname = false) : passes e = false := by
  simp [passes, h]

theorem untrustedRoot (e : Evidence) (h : e.chain = false) : passes e = false := by
  simp [passes, h]

theorem noFallback (e : Evidence) (h : e.group = .x25519) : passes e = false := by
  simp [passes, h]

theorem rejectResumption (e : Evidence) (h : e.resumed = true) : passes e = false := by
  simp [passes, h]

def clientShare : Group → Nat
  | .x25519 => 32
  | .hybrid => 1216

def serverShare : Group → Nat
  | .x25519 => 32
  | .hybrid => 1120

theorem shareOverhead :
    clientShare .hybrid - clientShare .x25519 = 1184 ∧
    serverShare .hybrid - serverShare .x25519 = 1088 ∧
    (clientShare .hybrid + serverShare .hybrid) -
      (clientShare .x25519 + serverShare .x25519) = 2272 := by decide

def countedBytes (returned : List Nat) : Nat := returned.sum

theorem bytePartition (left right : List Nat) :
    countedBytes (left ++ right) = countedBytes left + countedBytes right := by
  induction left with
  | nil => simp [countedBytes]
  | cons first rest ih =>
    change first + countedBytes (rest ++ right) =
      (first + countedBytes rest) + countedBytes right
    rw [ih, Nat.add_assoc]

theorem shortIoFixture : countedBytes [3, 2, 0] = 5 := by decide

def pairedDelta (hybrid baseline : Int) : Int := hybrid - baseline

theorem noSharedOffset (hybrid baseline offset : Int) :
    pairedDelta (hybrid + offset) (baseline + offset) = pairedDelta hybrid baseline := by
  unfold pairedDelta
  omega

theorem swapPair (hybrid baseline : Int) :
    pairedDelta baseline hybrid = -pairedDelta hybrid baseline := by
  unfold pairedDelta
  omega

def medianThree (a b c : Int) : Int :=
  max (min a b) (min (max a b) c)

theorem pairedFixture :
    medianThree (pairedDelta 7 5) (pairedDelta 8 10) (pairedDelta 12 9) = 2 := by decide

#print axioms commonMember
#print axioms singletonIncompatible
#print axioms registryDistinct
#print axioms acceptanceCriteria
#print axioms noHostname
#print axioms untrustedRoot
#print axioms noFallback
#print axioms rejectResumption
#print axioms shareOverhead
#print axioms bytePartition
#print axioms shortIoFixture
#print axioms noSharedOffset
#print axioms swapPair
#print axioms pairedFixture

end LocalTLS47
