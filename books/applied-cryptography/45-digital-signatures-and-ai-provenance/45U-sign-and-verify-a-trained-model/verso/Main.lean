import VersoManual
import Book

open Verso Doc
open Verso.Genre Manual

def config : Config where
  emitHtmlSingle := true
  emitHtmlMulti := false
  htmlDepth := 1
  sourceLink := some "https://github.com/AItoBit/programming-ai-cryptography-books/tree/main/books/applied-cryptography/45-digital-signatures-and-ai-provenance/45U-sign-and-verify-a-trained-model/verso"

-- The print renderer consumes this exact document tree after elaboration.
partial def printTree (p : Part Manual) : Lean.Json :=
  Lean.Json.mkObj [
    ("title", Lean.toJson p.titleString),
    ("blocks", Lean.toJson p.content),
    ("sections", .arr (p.subParts.map printTree))
  ]

def forPrint : ExtraStep := fun _ _ cfg _ doc => do
  IO.FS.createDirAll cfg.destination
  IO.FS.writeFile (cfg.destination / "book.json") (printTree doc).compress

def main (args : List String) : IO UInt32 :=
  manualMain (%doc Book) (options := args) (config := config) (extraSteps := [forPrint])


