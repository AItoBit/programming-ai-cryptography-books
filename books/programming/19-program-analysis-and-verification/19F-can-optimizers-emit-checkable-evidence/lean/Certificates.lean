import Std
namespace Certificates

inductive Rule where
  | addRight
  | mulRight
  deriving DecidableEq

inductive Op where
  | add
  | mul
  | sub
  deriving DecidableEq

def eval (op : Op) (x c : Nat) : Nat :=
  match op with
  | .add => (x + c) % 256
  | .mul => (x * c) % 256
  | .sub => (x + 256 - c % 256) % 256

def authorized (r : Rule) (op : Op) (literal : Nat) : Bool :=
  match r with
  | .addRight => decide (op = .add ∧ literal = 0)
  | .mulRight => decide (op = .mul ∧ literal = 1)

theorem correct (r : Rule) (op : Op) (literal x : Nat)
    (accepted : authorized r op literal = true) :
    eval op x literal = x % 256 := by
  cases r with
  | addRight =>
      have h : op = .add ∧ literal = 0 := of_decide_eq_true accepted
      obtain ⟨rfl, rfl⟩ := h
      simp [eval]
  | mulRight =>
      have h : op = .mul ∧ literal = 1 := of_decide_eq_true accepted
      obtain ⟨rfl, rfl⟩ := h
      simp [eval]

theorem reject_mismatch : authorized .addRight .mul 0 = false := rfl
theorem reject_other_constant : authorized .addRight .add 1 = false := rfl
theorem reject_subtraction : authorized .addRight .sub 0 = false := rfl
theorem wrap_example : eval .add 255 1 = 0 := by decide
theorem valid_add_sample : eval .add 255 0 = 255 := rfl
theorem valid_mul_sample : eval .mul 77 1 = 77 := rfl
theorem not_all_rewrites_fit : eval .sub 3 0 = 3 ∧ authorized .addRight .sub 0 = false :=
  ⟨rfl, rfl⟩

#print axioms correct
#print axioms reject_mismatch
#print axioms reject_other_constant
#print axioms reject_subtraction
#print axioms wrap_example
#print axioms valid_add_sample
#print axioms valid_mul_sample
#print axioms not_all_rewrites_fit
end Certificates
