import Std
namespace ShellRelease

abbrev Artifact := List UInt8

def publish (existing : Option Artifact) (attempt : Except String Artifact) : Option Artifact :=
  match attempt with
  | .ok bytes => some bytes
  | .error _ => existing

def matchArtifact (expected observed : Artifact) : Bool := decide (expected = observed)

theorem failure_preserves (old : Option Artifact) (reason : String) :
    publish old (.error reason) = old := rfl

theorem successful_replaces (old : Option Artifact) (bytes : Artifact) :
    publish old (.ok bytes) = some bytes := rfl

theorem match_exact (actual expected : Artifact) :
    matchArtifact expected actual = true ↔ expected = actual := by simp [matchArtifact]

theorem same_tree_same_archive {Tree : Type} (archive : Tree → Artifact)
    (a b : Tree) (same : a = b) : archive a = archive b := congrArg archive same

theorem distinct_args (path : String) :
    ("-C" :: path :: ["archive", "HEAD"]).length = 4 := rfl

theorem differing_byte_exercise : matchArtifact [1,2,3] [1,2,4] = false := by decide

#print axioms failure_preserves
#print axioms successful_replaces
#print axioms match_exact
#print axioms same_tree_same_archive
#print axioms distinct_args
#print axioms differing_byte_exercise
end ShellRelease
