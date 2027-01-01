namespace SourceSpans
def project (sourceStart outputStart generated : Nat) : Nat :=
  sourceStart + (generated-outputStart)

theorem copiedOffset (sourceStart outputStart relative : Nat) :
    project sourceStart outputStart (outputStart+relative) = sourceStart+relative := by
  unfold project
  omega

theorem editedPrefix (sourceStart outputStart relative added : Nat) :
    project (sourceStart+added) outputStart (outputStart+relative) =
      project sourceStart outputStart (outputStart+relative) + added := by
  simp [copiedOffset, Nat.add_assoc, Nat.add_comm, Nat.add_left_comm]

theorem duplicateOrigin (sourceStart outA outB relative : Nat) :
    project sourceStart outA (outA+relative) = project sourceStart outB (outB+relative) := by
  simp [copiedOffset]

theorem withinCopy (sourceStart outputStart relative width : Nat) (h : relative < width) :
    sourceStart ≤ project sourceStart outputStart (outputStart+relative) ∧
    project sourceStart outputStart (outputStart+relative) < sourceStart+width := by
  rw [copiedOffset]
  omega

theorem exerciseDuplicate :
    project 9 7 10 = 12 ∧ project 9 19 22 = 12 := by decide

theorem exerciseEdit :
    project (9+5) 7 10 = project 9 7 10 + 5 := by decide

#print axioms copiedOffset
#print axioms editedPrefix
#print axioms duplicateOrigin
#print axioms withinCopy
#print axioms exerciseDuplicate
#print axioms exerciseEdit
end SourceSpans
