namespace Importer

inductive Phase where
  | entry | input | staged | write | sealed | rename
  deriving DecidableEq, Repr

structure State where
  inputOpen : Bool
  outputOpen : Bool
  stagedFile : Bool
  output : List Nat
  deriving DecidableEq, Repr

def before (p : Phase) (old : List Nat) : State :=
  match p with
  | .entry => ⟨false,false,false,old⟩
  | .input => ⟨true,false,false,old⟩
  | .staged | .write => ⟨true,true,true,old⟩
  | .sealed | .rename => ⟨false,false,true,old⟩

def unwind (state : State) : State :=
  ⟨false,false,false,state.output⟩

def commit (state : State) (payload : List Nat) : Option State :=
  if state.inputOpen || state.outputOpen || !state.stagedFile then none
  else some ⟨false,false,false,payload⟩

def encode (xs : List Nat) : List Nat := xs.map (fun x => 2*x)

theorem earlyExit (p : Phase) (old : List Nat) :
    unwind (before p old) = ⟨false,false,false,old⟩ := by
  cases p <;> rfl

theorem cleanupIdempotent (s : State) : unwind (unwind s) = unwind s := rfl

theorem stagingDoesNotPublish (p : Phase) (old : List Nat) :
    (before p old).output = old := by cases p <;> rfl

theorem writesCannotCommit (old payload : List Nat) :
    commit (before .write old) payload = none := rfl

theorem sealedCanCommit (old payload : List Nat) :
    commit (before .sealed old) payload = some ⟨false,false,false,payload⟩ := rfl

theorem doublingPreservesLength (xs : List Nat) : (encode xs).length = xs.length := by
  simp [encode]

theorem exerciseCancelWrite :
    unwind (before .write [91]) = ⟨false,false,false,[91]⟩ := earlyExit .write [91]

theorem exerciseMalformedSecond :
    (unwind (before .write [91])).output = [91] ∧
    commit (before .write [91]) [2] = none := by decide

theorem exercisePublish :
    commit (before .rename [91]) (encode [7,3,999999])
    = some ⟨false,false,false,[14,6,1999998]⟩ := by decide

#print axioms earlyExit
#print axioms cleanupIdempotent
#print axioms stagingDoesNotPublish
#print axioms writesCannotCommit
#print axioms sealedCanCommit
#print axioms doublingPreservesLength
#print axioms exerciseCancelWrite
#print axioms exerciseMalformedSecond
#print axioms exercisePublish

end Importer
