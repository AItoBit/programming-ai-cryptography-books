namespace Polynomial
inductive Expr where
  | num (n : Nat)
  | arg
  | add (a b : Expr)
  | mul (a b : Expr)

def evaluate (x : Nat) : Expr → Nat
  | .num n => n
  | .arg => x
  | .add a b => evaluate x a + evaluate x b
  | .mul a b => evaluate x a * evaluate x b

def horner (x : Nat) : List Nat → Nat
  | [] => 0
  | coefficient::rest => coefficient + x*horner x rest

def generate : List Nat → Expr
  | [] => .num 0
  | coefficient::rest => .add (.num coefficient) (.mul .arg (generate rest))

def size : Expr → Nat
  | .num _ | .arg => 1
  | .add a b | .mul a b => 1 + size a + size b

theorem specializeExact (coefficients : List Nat) (x : Nat) :
    evaluate x (generate coefficients) = horner x coefficients := by
  induction coefficients with
  | nil => rfl
  | cons coefficient tail ih => simp [evaluate,generate,horner,ih]

theorem linearSize (coefficients : List Nat) :
    size (generate coefficients) = 1 + 4*coefficients.length := by
  induction coefficients with
  | nil => rfl
  | cons coefficient tail ih =>
    simp [generate,size,ih] <;> omega

theorem exerciseConstant : evaluate 3 (generate [1]) = 1 := rfl
theorem exerciseQuadratic : evaluate 5 (generate [2,3,4]) = 117 := rfl
theorem exerciseEmpty : evaluate 2 (generate []) = 0 := rfl
theorem exerciseSize : size (generate [2,3,4]) = 13 := rfl

#print axioms specializeExact
#print axioms linearSize
#print axioms exerciseConstant
#print axioms exerciseQuadratic
#print axioms exerciseEmpty
#print axioms exerciseSize
end Polynomial
