import Relation
open RunningMachine

def tokens (separator : Char) (s : String) : List String :=
  if s.isEmpty then [] else s.splitOn (String.singleton separator)

def readNat (s : String) : Except String Nat :=
  match s.toNat? with
  | some n => .ok n
  | none => .error ("bad number: " ++ s)

def readPair (s : String) : Except String (Nat × Nat) := do
  match tokens '=' s with
  | [a, v] =>
    let x ← readNat a
    let y ← readNat v
    if x < 65536 && y < 65536 then pure (x,y) else throw "data out of range"
  | _ => throw "bad memory cell"

def emit (id : String) (retired : Nat) (status : String) (s : State) (event : String) : IO Unit :=
  IO.println (String.intercalate "," ([id,toString retired,status] ++ (snapshot s).map toString ++ [event]))

def replay (id : String) (p : List Nat) : Nat → Nat → State → IO Unit
  | 0, k, s => emit id k "fuel" s "-"
  | n+1, k, s => do
    match p[s.pc]? with
    | none => emit id k "fetch" s "-"
    | some bits =>
      match decode bits with
      | none => emit id k "opcode" s "-"
      | some op =>
        let event := match op with
          | .store r a => toString (get s a) ++ "=" ++ toString (get s r)
          | _ => "-"
        match step p s with
        | none => throw (IO.userError "reference mismatch before retirement")
        | some next =>
          if next.halted then emit id (k+1) "halt" next event
          else
            emit id (k+1) "step" next event
            replay id p n (k+1) next

def parseCase (line : String) : Except String (String × Nat × List Nat × State) := do
  match line.splitOn "," with
  | [id,f,image,data] =>
    let fuel ← readNat f
    let words ← (tokens ':' image).mapM readNat
    let cells ← (tokens ':' data).mapM readPair
    if id.isEmpty || fuel > 2000 || words.length > 1024 || words.any (· ≥ 65536) ||
        (cells.map Prod.fst).eraseDups.length != cells.length then throw "fixture outside protocol"
    let mem := fun a => ((cells.find? (fun p => p.1 == a)).map Prod.snd).getD 0
    pure (id, fuel, words, { mem := mem })
  | _ => throw "bad case record"

def main (args : List String) : IO UInt32 := do
  match args with
  | [filename] =>
    let contents ← IO.FS.readFile filename
    for line in contents.splitOn "\n" do
      if !line.isEmpty then
        match parseCase line with
        | .error err => throw (IO.userError err)
        | .ok (id,fuel,words,s) =>
          emit id 0 "start" s "-"
          replay id words fuel 0 s
    pure 0
  | _ => throw (IO.userError "usage: reference CORPUS")
