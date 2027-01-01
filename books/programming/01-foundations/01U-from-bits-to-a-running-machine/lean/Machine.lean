import Init
import Lean.Elab.Tactic.Omega

namespace RunningMachine

def word (a : Nat) : Nat := a % 65536

def decrement (a : Nat) : Nat := word (a + 65535)

def addImmediate (a field : Nat) : Nat :=
  if field < 512 then word (a + field) else word (a + field + 64512)

inductive Op where
  | movi (r imm : Nat)
  | load (r addr : Nat)
  | add (r src : Nat)
  | addi (r imm : Nat)
  | dec (r : Nat)
  | jnz (r target : Nat)
  | store (r addr : Nat)
  | halt
  deriving DecidableEq

def decode (bits : Nat) : Option Op :=
  let r := bits / 1024 % 4
  let low := bits % 1024
  let s := low / 256
  match bits / 4096 with
  | 0 => some (.movi r low)
  | 1 => if low % 256 = 0 then some (.load r s) else none
  | 2 => if low % 256 = 0 then some (.add r s) else none
  | 3 => some (.addi r low)
  | 4 => if low = 0 then some (.dec r) else none
  | 5 => some (.jnz r low)
  | 6 => if low % 256 = 0 then some (.store r s) else none
  | 7 => if bits % 4096 = 0 then some .halt else none
  | _ => none

structure State where
  pc : Nat := 0
  r0 : Nat := 0
  r1 : Nat := 0
  r2 : Nat := 0
  r3 : Nat := 0
  mem : Nat → Nat := fun _ => 0
  halted : Bool := false

def get (m : State) : Nat → Nat
  | 0 => m.r0
  | 1 => m.r1
  | 2 => m.r2
  | _ => m.r3

def put (m : State) (r a : Nat) : State :=
  match r with
  | 0 => { m with r0 := a }
  | 1 => { m with r1 := a }
  | 2 => { m with r2 := a }
  | _ => { m with r3 := a }

def execute (ins : Op) (m : State) : State :=
  let next := { m with pc := m.pc + 1 }
  match ins with
  | .movi r v => put next r v
  | .load r p => put next r (m.mem (get m p))
  | .add r s => put next r (word (get m r + get m s))
  | .addi r i => put next r (addImmediate (get m r) i)
  | .dec r => put next r (decrement (get m r))
  | .jnz r j => if get m r = 0 then next else { next with pc := j }
  | .store r p => { next with mem := fun a => if a = get m p then get m r else m.mem a }
  | .halt => { next with halted := true }

def step (program : List Nat) (m : State) : Option State := do
  if m.halted then none else
    let bits ← program[m.pc]?
    let ins ← decode bits
    some (execute ins m)

def run (program : List Nat) : Nat → State → Option (List State)
  | 0, _ => none
  | n+1, m => do
    let next ← step program m
    if next.halted then some [m, next] else
      let tail ← run program n next
      some (m :: tail)

def snapshot (m : State) : List Nat :=
  [m.pc, m.r0, m.r1, m.r2, m.r3, if m.halted then 1 else 0]

def snapshots (result : Option (List State)) : Option (List (List Nat)) :=
  result.map (List.map snapshot)

theorem wordBound (a : Nat) : word a < 65536 := Nat.mod_lt _ (by decide)

def accumulate (a : Nat) : List Nat → Nat
  | [] => word a
  | x :: xs => accumulate (word (a + x)) xs

theorem accumulateFormula (a : Nat) (xs : List Nat) :
    accumulate a xs = word (a + xs.sum) := by
  induction xs generalizing a with
  | nil => simp [accumulate]
  | cons x xs ih => simp [accumulate, ih, word, Nat.add_assoc]

theorem moviFields (r imm : Nat) (hr : r < 4) (hi : imm < 1024) :
    decode (1024 * r + imm) = some (.movi r imm) := by
  unfold decode
  have ho : (1024 * r + imm) / 4096 = 0 := by omega
  have hd : (1024 * r + imm) / 1024 % 4 = r := by omega
  have hl : (1024 * r + imm) % 1024 = imm := by omega
  rw [ho, hd, hl]

theorem addFields (r s : Nat) (hr : r < 4) (hs : s < 4) :
    decode (8192 + 1024 * r + 256 * s) = some (.add r s) := by
  unfold decode
  have ho : (8192 + 1024 * r + 256 * s) / 4096 = 2 := by omega
  have hd : (8192 + 1024 * r + 256 * s) / 1024 % 4 = r := by omega
  have hl : (8192 + 1024 * r + 256 * s) % 1024 = 256 * s := by omega
  rw [ho, hd, hl]
  simp

theorem stepDeterministic (p : List Nat) (m x y : State)
    (hx : step p m = some x) (hy : step p m = some y) : x = y :=
  Option.some.inj (hx.symm.trans hy)

theorem branchZero (m : State) (r j : Nat) (h : get m r = 0) :
    (execute (.jnz r j) m).pc = m.pc + 1 := by simp [execute, h]

theorem branchTaken (m : State) (r j : Nat) (h : get m r ≠ 0) :
    (execute (.jnz r j) m).pc = j := by simp [execute, h]

theorem storeAt (m : State) (r p : Nat) :
    (execute (.store r p) m).mem (get m p) = get m r := by simp [execute]

theorem storeElsewhere (m : State) (r p a : Nat) (h : a ≠ get m p) :
    (execute (.store r p) m).mem a = m.mem a := by simp [execute, h]

theorem wrapBoundary : decrement 0 = 65535 ∧ addImmediate 0 1023 = 65535 ∧
    addImmediate 65535 1 = 0 := by decide

theorem unknownOrReserved :
    decode 0x8000 = none ∧ decode 0x7001 = none ∧ decode 0x2001 = none := by decide

def inputMemory : Nat → Nat
  | 32 => 3
  | 33 => 1
  | 34 => 4
  | 35 => 1
  | 36 => 5
  | _ => 0

def initial : State := { mem := inputMemory }
def sumProgram : List Nat := [0x0000, 0x0420, 0x0805, 0x1d00, 0x2300, 0x3401, 0x4800, 0x5803, 0x7000]
def storeProgram : List Nat := sumProgram.take 8 ++ [0x6100, 0x7000]

def handTrace : List (List Nat) :=
  [[0,0,0,0,0,0], [1,0,0,0,0,0], [2,0,32,0,0,0], [3,0,32,5,0,0],
   [4,0,32,5,3,0], [5,3,32,5,3,0], [6,3,33,5,3,0], [7,3,33,4,3,0], [3,3,33,4,3,0],
   [4,3,33,4,1,0], [5,4,33,4,1,0], [6,4,34,4,1,0], [7,4,34,3,1,0], [3,4,34,3,1,0],
   [4,4,34,3,4,0], [5,8,34,3,4,0], [6,8,35,3,4,0], [7,8,35,2,4,0], [3,8,35,2,4,0],
   [4,8,35,2,1,0], [5,9,35,2,1,0], [6,9,36,2,1,0], [7,9,36,1,1,0], [3,9,36,1,1,0],
   [4,9,36,1,5,0], [5,14,36,1,5,0], [6,14,37,1,5,0], [7,14,37,0,5,0], [8,14,37,0,5,0],
   [9,14,37,0,5,1]]

theorem completeTrace : snapshots (run sumProgram 29 initial) = some handTrace := by decide

theorem exactFuel : (run sumProgram 28 initial).isNone = true := by decide

def finalWord (p : List Nat) (n a : Nat) : Option Nat := do
  let states ← run p n initial
  let m ← states.getLast?
  some (m.mem a)

theorem storedResult : finalWord storeProgram 30 37 = some 14 ∧
    finalWord storeProgram 30 36 = some 5 := by decide

theorem loopFuel : (run [0x0801, 0x5801] 12 {}).isNone = true := by decide

theorem wrapProgram :
    (snapshots (run [0x4000, 0x37ff, 0x3001, 0x7000] 4 {})).map List.getLast? =
    some (some [4,0,65535,0,0,1]) := by decide

#print axioms wordBound
#print axioms accumulateFormula
#print axioms moviFields
#print axioms addFields
#print axioms stepDeterministic
#print axioms branchZero
#print axioms branchTaken
#print axioms storeAt
#print axioms storeElsewhere
#print axioms wrapBoundary
#print axioms unknownOrReserved
#print axioms completeTrace
#print axioms exactFuel
#print axioms storedResult
#print axioms loopFuel
#print axioms wrapProgram

end RunningMachine
