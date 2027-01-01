namespace Bytecode

def wordAdd (a b : Nat) : Nat := (a + b) % (2 ^ 64)

inductive Expr where
  | constant (n : Nat)
  | argument
  | plus (a b : Expr)
  | select (test yes no : Expr)
  | call (arg body : Expr)

def eval : Expr → Nat → Nat
  | .constant n, _ => n
  | .argument, x => x
  | .plus a b, x => wordAdd (eval a x) (eval b x)
  | .select c yes no, x => if eval c x = 0 then eval no x else eval yes x
  | .call arg body, x => eval body (eval arg x)

inductive Code where
  | done
  | push (n : Nat) (k : Code)
  | load (k : Code)
  | add (k : Code)
  | branch (yes no : Code)
  | invoke (body k : Code)

def run : Code → Nat → List Nat → Option (List Nat)
  | .done, _, s => some s
  | .push n k, x, s => run k x (n :: s)
  | .load k, x, s => run k x (x :: s)
  | .add k, x, b :: a :: s => run k x (wordAdd a b :: s)
  | .branch yes no, x, c :: s => if c = 0 then run no x s else run yes x s
  | .invoke body k, x, arg :: s =>
    match run body arg [] with
    | some [v] => run k x (v :: s)
    | _ => none
  | _, _, _ => none

def compile : Expr → Code → Code
  | .constant n, k => .push n k
  | .argument, k => .load k
  | .plus a b, k => compile a (compile b (.add k))
  | .select c yes no, k => compile c (.branch (compile yes k) (compile no k))
  | .call arg body, k => compile arg (.invoke (compile body .done) k)

theorem compiler_correct (e : Expr) (k : Code) (x : Nat) (s : List Nat) :
    run (compile e k) x s = run k x (eval e x :: s) := by
  induction e generalizing k x s with
  | constant n => rfl
  | argument => rfl
  | plus a b ia ib => simp [compile, ia, ib, run, eval]
  | select c yes no ic iy ino =>
    by_cases h : eval c x = 0 <;> simp [compile, ic, run, eval, h, iy, ino]
  | call arg body ia ib =>
    simp [compile, ia, run, ib, eval]

theorem leaves_one_word (e : Expr) (x : Nat) (s : List Nat) :
    run (compile e .done) x s = some (eval e x :: s) :=
  compiler_correct e .done x s

theorem empty_stack_rejects_add (x : Nat) : run (.add .done) x [] = none := rfl

theorem zero_branch : eval (.select (.constant 0) (.constant 5) (.constant 9)) 1 = 9 := rfl

theorem isolated_call_preserves_caller :
    eval (.plus (.call (.constant 4) (.plus .argument .argument)) .argument) 3 = 11 := rfl

theorem repaired_add : eval (.plus (.constant 7) (.constant 2)) 0 = 9 := rfl

#print axioms compiler_correct
#print axioms leaves_one_word
#print axioms empty_stack_rejects_add
#print axioms zero_branch
#print axioms isolated_call_preserves_caller
#print axioms repaired_add

end Bytecode
