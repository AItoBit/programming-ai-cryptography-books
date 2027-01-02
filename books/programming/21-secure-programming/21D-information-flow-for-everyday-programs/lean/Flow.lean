import Std
namespace Flow
structure Store where
  low : Nat
  high : Nat
inductive Expr where
  | lit (n : Nat) | publicValue | privateValue | plus (a b : Expr)
def hidden : Expr → Bool
  | .lit _ | .publicValue => false
  | .privateValue => true
  | .plus a b => hidden a || hidden b
def eval (s : Store) : Expr → Nat
  | .lit n => n
  | .publicValue => s.low
  | .privateValue => s.high
  | .plus a b => eval s a + eval s b
inductive Command where
  | skip | assignLow (e : Expr) | assignHigh (e : Expr)
  | seq (a b : Command) | branch (e : Expr) (yes no : Command)
def check (pc : Bool) : Command → Bool
  | .skip | .assignHigh _ => true
  | .assignLow e => !pc && !hidden e
  | .seq a b => check pc a && check pc b
  | .branch e a b => check (pc || hidden e) a && check (pc || hidden e) b
def run (s : Store) : Command → Store
  | .skip => s
  | .assignLow e => {s with low := eval s e}
  | .assignHigh e => {s with high := eval s e}
  | .seq a b => run (run s a) b
  | .branch e a b => if eval s e = 0 then run s a else run s b
theorem expression (e : Expr) (s t : Store) (same : s.low = t.low) (ok : hidden e = false) :
    eval s e = eval t e := by
  induction e with
  | lit _ => rfl
  | publicValue => exact same
  | privateValue => contradiction
  | plus a b ha hb =>
    simp only [hidden, Bool.or_eq_false_iff] at ok
    simp [eval, ha ok.1, hb ok.2]
theorem frame (c : Command) (s : Store) (ok : check true c = true) : (run s c).low = s.low := by
  induction c generalizing s with
  | skip => rfl
  | assignLow e => simp [check] at ok
  | assignHigh _ => rfl
  | seq a b ia ib =>
    simp only [check, Bool.and_eq_true] at ok
    exact (ib (run s a) ok.2).trans (ia s ok.1)
  | branch e a b ia ib =>
    simp only [check, Bool.true_or, Bool.and_eq_true] at ok
    by_cases z : eval s e = 0
    · simpa [run,z] using ia s ok.1
    · simpa [run,z] using ib s ok.2
theorem noninterference (c : Command) (s t : Store) (same : s.low = t.low)
    (ok : check false c = true) : (run s c).low = (run t c).low := by
  induction c generalizing s t with
  | skip => exact same
  | assignHigh _ => exact same
  | assignLow e =>
    have pub : hidden e = false := by simpa [check] using ok
    exact expression e s t same pub
  | seq a b ia ib =>
    simp only [check, Bool.and_eq_true] at ok
    exact ib (run s a) (run t a) (ia s t same ok.1) ok.2
  | branch e a b ia ib =>
    by_cases pub : hidden e = false
    · have good : check false a = true ∧ check false b = true := by simpa [check, pub] using ok
      have equal := expression e s t same pub
      by_cases z : eval s e = 0
      · have z' : eval t e = 0 := equal.symm.trans z
        simpa [run,z,z'] using ia s t same good.1
      · have z' : eval t e ≠ 0 := fun h => z (equal.trans h)
        simpa [run,z,z'] using ib s t same good.2
    · have priv : hidden e = true := by cases h : hidden e <;> simp_all
      have good : check true a = true ∧ check true b = true := by simpa [check, priv] using ok
      have left : (run s (.branch e a b)).low = s.low := by
        by_cases z : eval s e = 0
        · simpa [run,z] using frame a s good.1
        · simpa [run,z] using frame b s good.2
      have right : (run t (.branch e a b)).low = t.low := by
        by_cases z : eval t e = 0
        · simpa [run,z] using frame a t good.1
        · simpa [run,z] using frame b t good.2
      exact left.trans (same.trans right.symm)
def implicit : Command := .branch .privateValue (.assignLow (.lit 7)) (.assignLow (.lit 9))
theorem direct_rejected : check false (.assignLow .privateValue) = false := rfl
theorem implicit_rejected : check false implicit = false := rfl
theorem implicit_changes_projection : (run ⟨3,0⟩ implicit).low ≠ (run ⟨3,1⟩ implicit).low := by decide
theorem harmless_private : check false (.branch .privateValue (.assignHigh (.lit 7)) .skip) = true := rfl
#print axioms expression
#print axioms frame
#print axioms noninterference
#print axioms direct_rejected
#print axioms implicit_rejected
#print axioms implicit_changes_projection
#print axioms harmless_private
end Flow
