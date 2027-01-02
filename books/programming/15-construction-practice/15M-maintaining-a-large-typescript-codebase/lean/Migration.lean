namespace Migration

inductive Form where | direct | computed
  deriving DecidableEq

structure Reference where
  symbol : Nat
  form : Form
  spelling : String

def migrate (target : Nat) (replacement : String) (ref : Reference) : Reference :=
  if ref.symbol = target ∧ ref.form = .direct then { ref with spelling := replacement } else ref

theorem retains_symbol (target : Nat) (replacement : String) (ref : Reference) :
    (migrate target replacement ref).symbol = ref.symbol := by
  unfold migrate
  split <;> rfl

theorem skips_homonym (target : Nat) (replacement : String) (ref : Reference)
    (h : ref.symbol ≠ target) : migrate target replacement ref = ref := by
  simp [migrate,h]

theorem computed_for_review (target : Nat) (replacement : String) (ref : Reference)
    (h : ref.form = .computed) : migrate target replacement ref = ref := by
  simp [migrate,h]

theorem direct_moves (ref : Reference) (target : Nat) (replacement : String)
    (hs : ref.symbol = target) (hf : ref.form = .direct) :
    (migrate target replacement ref).spelling = replacement := by
  simp [migrate,hs,hf]

def fixture : List Reference :=
  [⟨1,.direct,"legacyQuote"⟩,⟨2,.direct,"legacyQuote"⟩,⟨1,.computed,"legacyQuote"⟩]

theorem fixture_result :
    (fixture.map (migrate 1 "quoteFor")).map Reference.spelling =
        ["quoteFor","legacyQuote","legacyQuote"] := by decide

#print axioms retains_symbol
#print axioms skips_homonym
#print axioms computed_for_review
#print axioms direct_moves
#print axioms fixture_result

end Migration
