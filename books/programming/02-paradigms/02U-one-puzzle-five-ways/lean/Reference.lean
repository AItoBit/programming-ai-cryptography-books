import Timetable
open Timetable

def render (s : SlotTriple) : String := String.intercalate ":" ([s.a,s.b,s.c].map toString)

def parse (line : String) : Option (Nat × Calendar) := do
  match ← (line.splitOn ",").mapM String.toNat? with
  | [id,a,b,c,d,p] =>
    if a < 16 && b < 16 && c < 16 && d < 8 && p < 64 then
      some (id,⟨a,b,c,d,p⟩)
    else none
  | _ => none

def main (args : List String) : IO UInt32 := do
  match args with
  | [path] =>
    let file ← IO.FS.readFile path
    for line in file.splitOn "\n" do
      if !line.isEmpty then
        match parse line with
        | some (id,p) => IO.println (toString id ++ "," ++ String.intercalate "|" ((solve p).map render))
        | none => throw (IO.userError "invalid calendar")
    pure 0
  | _ => throw (IO.userError "usage: timetable FILE")
