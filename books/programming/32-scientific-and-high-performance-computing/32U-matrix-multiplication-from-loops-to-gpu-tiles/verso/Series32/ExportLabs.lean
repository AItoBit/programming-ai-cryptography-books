import VersoManual
import Labs
open Verso Doc
open Verso.Genre Manual

partial def asJson (p : Part Manual) : Lean.Json :=
  Lean.Json.mkObj [
    ("title", Lean.toJson p.titleString),
    ("blocks", Lean.toJson p.content),
    ("sections", .arr (p.subParts.map asJson))
  ]

def exportLab (name : String) : ExtraStep := fun _ _ _ _ doc => do
  let destination := System.FilePath.mk "_out" / name
  IO.FS.createDirAll destination
  IO.FS.writeFile (destination / "book.json") (asJson doc).compress

def renderLab (name : String) (doc : Part Manual) : IO UInt32 :=
  manualMain doc (options := ["--output","_out/" ++ name])
    (config := { emitHtmlSingle := true, emitHtmlMulti := false, htmlDepth := 1 })
    (extraSteps := [exportLab name])

def main : IO UInt32 := do
  let m ← renderLab "32M" (%doc Labs.Heat)
  if m != 0 then return m
  renderLab "32D" (%doc Labs.Budget)

