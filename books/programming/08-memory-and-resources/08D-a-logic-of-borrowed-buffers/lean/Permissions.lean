namespace BorrowedBuffers

abbrev Client := Fin 3
abbrev Buffer := Fin 2

inductive Mode where
  | free
  | readers (members : List Client)
  | writer (holder : Client)
  deriving DecidableEq, Repr

inductive Action where
  | readIn | readOut | writeIn | writeOut
  deriving DecidableEq, Repr

def transition (mode : Mode) (action : Action) (byClient : Client) : Option Mode :=
  match mode, action with
  | .free, .readIn => some (.readers [byClient])
  | .readers group, .readIn =>
    if group.contains byClient then none else some (.readers (byClient :: group))
  | .readers group, .readOut =>
    if group.contains byClient then
      let remaining := group.filter (· != byClient)
      some (if remaining.isEmpty then .free else .readers remaining)
    else none
  | .free, .writeIn => some (.writer byClient)
  | .writer holder, .writeOut => if holder == byClient then some .free else none
  | _, _ => none

def hasWrite (mode : Mode) (client : Client) : Prop := mode = .writer client
def canRead (mode : Mode) (client : Client) : Bool :=
  match mode with
  | .free => false
  | .readers members => members.contains client
  | .writer holder => holder == client

theorem onlyOneWriter (s : Mode) (p q : Client)
    (first : hasWrite s p) (second : hasWrite s q) : p = q := by
  change s = .writer p at first
  change s = .writer q at second
  have same : Mode.writer p = Mode.writer q := first.symm.trans second
  cases same
  rfl

theorem foreignReadDenied (p q : Client) (distinct : p ≠ q) :
    canRead (.writer p) q = false := by
  simp only [canRead]
  cases h : (p == q) with
  | false => rfl
  | true => exact False.elim (distinct (eq_of_beq h))

theorem sharedWriterDenied (members : List Client) (p : Client) :
    transition (.readers members) .writeIn p = none := rfl

abbrev Bank := Buffer → Mode

def update (bank : Bank) (buffer : Buffer) (mode : Mode) : Bank :=
  fun i => if i = buffer then mode else bank i

theorem otherBufferPreserved (b : Bank) (target other : Buffer) (new : Mode)
    (separate : other ≠ target) :
    update b target new other = b other := by simp [update,separate]

def bytePosition (b : Buffer) (i : Fin 8) : Nat := 8 * b.val + i.val

theorem separateBytes (a b : Buffer) (i j : Fin 8) (distinct : a ≠ b) :
    bytePosition a i ≠ bytePosition b j := by
  intro equal
  have hi := i.isLt
  have hj := j.isLt
  unfold bytePosition at equal
  have same : a.val = b.val := by omega
  exact distinct (Fin.ext same)

theorem exerciseSharing :
    transition .free .readIn 0 = some (.readers [0]) ∧
    transition (.readers [0]) .readIn 1 = some (.readers [1,0]) ∧
    transition (.readers [1,0]) .writeIn 2 = none ∧
    transition (.readers [1,0]) .readOut 0 = some (.readers [1]) ∧
    transition (.readers [1]) .readOut 1 = some .free := by decide

def exampleBank : Bank := update (update (fun _ => .free) 1 (.writer 2)) 0 (.writer 0)

def writeValue (mode : Mode) (actor : Client) (index : Nat) (value : UInt8) : Option UInt8 :=
  if mode = .writer actor ∧ index < 8 then some value else none

theorem exerciseWriting :
    exampleBank 0 = .writer 0 ∧
    exampleBank 1 = .writer 2 ∧
    writeValue (exampleBank 0) 2 0 99 = none ∧
    writeValue (exampleBank 0) 0 0 37 = some 37 ∧
    writeValue (exampleBank 1) 2 8 21 = none := by decide

theorem exerciseRelease :
    transition (.writer 0) .writeOut 1 = none ∧
    transition (.writer 0) .writeOut 0 = some .free ∧
    transition .free .readIn 1 = some (.readers [1]) := by decide

#print axioms onlyOneWriter
#print axioms foreignReadDenied
#print axioms sharedWriterDenied
#print axioms otherBufferPreserved
#print axioms separateBytes
#print axioms exerciseSharing
#print axioms exerciseWriting
#print axioms exerciseRelease
end BorrowedBuffers
