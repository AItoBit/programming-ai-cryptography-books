namespace Inlining

inductive Expr where
  | lit (value : Int)
  | var (index : Nat)
  | add (left right : Expr)
  | bind (rhs body : Expr)
  deriving Repr, DecidableEq

def extend {α : Type} (head : α) (tail : Nat → α) : Nat → α
  | 0 => head
  | n + 1 => tail n

def eval (env : Nat → Int) : Expr → Int
  | .lit value => value
  | .var index => env index
  | .add left right => eval env left + eval env right
  | .bind rhs body => eval (extend (eval env rhs) env) body

def liftRen (renameIndex : Nat → Nat) : Nat → Nat
  | 0 => 0
  | n + 1 => renameIndex n + 1

def rename (r : Nat → Nat) : Expr → Expr
  | .lit value => .lit value
  | .var index => .var (r index)
  | .add left right => .add (rename r left) (rename r right)
  | .bind rhs body => .bind (rename r rhs) (rename (liftRen r) body)

theorem renamedEnvironment (env : Nat → Int) (value : Int) (r : Nat → Nat) :
    (fun n => extend value env (liftRen r n)) = extend value (fun n => env (r n)) := by
  funext n
  cases n <;> rfl

theorem evalRename (e : Expr) (env : Nat → Int) (r : Nat → Nat) :
    eval env (rename r e) = eval (fun n => env (r n)) e := by
  induction e generalizing env r with
  | lit => rfl
  | var => rfl
  | add left right ihLeft ihRight =>
    simp only [rename, eval, ihLeft, ihRight]
  | bind rhs body ihRhs ihBody =>
    simp only [rename, eval, ihRhs, ihBody, renamedEnvironment]

def liftSub (s : Nat → Expr) : Nat → Expr
  | 0 => .var 0
  | n + 1 => rename Nat.succ (s n)

def subst (s : Nat → Expr) : Expr → Expr
  | .lit value => .lit value
  | .var index => s index
  | .add left right => .add (subst s left) (subst s right)
  | .bind rhs body => .bind (subst s rhs) (subst (liftSub s) body)

theorem substitutedEnvironment (env : Nat → Int) (value : Int) (s : Nat → Expr) :
    (fun n => eval (extend value env) (liftSub s n)) =
    extend value (fun n => eval env (s n)) := by
  funext n
  cases n with
  | zero => rfl
  | succ n =>
    change eval (extend value env) (rename Nat.succ (s n)) = eval env (s n)
    rw [evalRename]
    rfl

theorem evalSubst (e : Expr) (env : Nat → Int) (s : Nat → Expr) :
    eval env (subst s e) = eval (fun n => eval env (s n)) e := by
  induction e generalizing env s with
  | lit => rfl
  | var => rfl
  | add left right ihLeft ihRight =>
    simp only [subst, eval, ihLeft, ihRight]
  | bind rhs body ihRhs ihBody =>
    simp only [subst, eval, ihRhs, ihBody, substitutedEnvironment]

def removeBinder (rhs : Expr) : Nat → Expr :=
  extend rhs Expr.var

def inline (rhs body : Expr) : Expr := subst (removeBinder rhs) body

theorem inlineCorrect (env : Nat → Int) (rhs body : Expr) :
    eval env (inline rhs body) = eval env (.bind rhs body) := by
  unfold inline
  rw [evalSubst]
  change eval (fun n => eval env (removeBinder rhs n)) body =
    eval (extend (eval env rhs) env) body
  congr 1
  funext n
  cases n <;> rfl

theorem exerciseRemovingBinder (env : Nat → Int) (rhs : Expr) :
    eval env (inline rhs (.add (.var 0) (.var 1))) = eval env rhs + env 0 := by
  rfl

theorem exerciseShadowing :
    eval (extend 9 (fun _ => 0)) (inline (.var 0) (.bind (.lit 7) (.var 1))) = 9 ∧
    eval (extend 9 (fun _ => 0)) (.bind (.lit 7) (.var 0)) = 7 := by
  decide

inductive Eff where
  | tick
  | lit (value : Int)
  | var (index : Nat)
  | add (left right : Eff)
  | bind (rhs body : Eff)

def execute (env : Nat → Int) (ticks : Nat) : Eff → Int × Nat
  | .tick => (Int.ofNat ticks, ticks + 1)
  | .lit value => (value, ticks)
  | .var index => (env index, ticks)
  | .add left right =>
    let (a, next) := execute env ticks left
    let (b, final) := execute env next right
    (a + b, final)
  | .bind rhs body =>
    let (value, next) := execute env ticks rhs
    execute (extend value env) next body

theorem exerciseTick :
    execute (fun _ => 0) 0 (.bind .tick (.add (.var 0) (.var 0))) = (0, 1) ∧
    execute (fun _ => 0) 0 (.add .tick .tick) = (1, 2) ∧
    execute (fun _ => 0) 0 (.bind .tick (.lit 5)) = (5, 1) ∧
    execute (fun _ => 0) 0 (.lit 5) = (5, 0) := by
  decide

#print axioms evalRename
#print axioms evalSubst
#print axioms inlineCorrect
#print axioms exerciseRemovingBinder
#print axioms exerciseShadowing
#print axioms exerciseTick
end Inlining
