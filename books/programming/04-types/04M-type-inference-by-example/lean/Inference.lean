import Lean.Elab.Tactic.Omega

namespace Inference

inductive Ty where
  | int | bool | var (idx : Nat)
  | arr (arg result : Ty)
  | pair (first second : Ty)
  deriving DecidableEq, Repr

def free : Ty → List Nat
  | .int | .bool => []
  | .var i => [i]
  | .arr a b | .pair a b => free a ++ free b

def replace (i : Nat) (image : Ty) : Ty → Ty
  | .var j => if j = i then image else .var j
  | .arr a b => .arr (replace i image a) (replace i image b)
  | .pair a b => .pair (replace i image a) (replace i image b)
  | .int => .int
  | .bool => .bool

theorem replacementRemoves (i : Nat) (image t : Ty) (safe : i ∉ free image) :
    i ∉ free (replace i image t) := by
  induction t with
  | int | bool => simp [replace,free]
  | var j =>
    by_cases eq : j = i
    · simpa [replace,eq] using safe
    · simp [replace,eq,Ne.symm eq,free]
  | arr a b ia ib | pair a b ia ib => simp [replace,free,ia,ib]

theorem replacementFixed (i : Nat) (image t : Ty) (absent : i ∉ free t) :
    replace i image t = t := by
  induction t with
  | int | bool => rfl
  | var j =>
    have unequal : j ≠ i := by
      simpa [free,eq_comm] using absent
    simp [replace,unequal]
  | arr a b ia ib | pair a b ia ib =>
    have parts : i ∉ free a ∧ i ∉ free b := by simpa [free] using absent
    simp [replace,ia parts.1,ib parts.2]

theorem replacementIdempotent (i : Nat) (image t : Ty) (safe : i ∉ free image) :
    replace i image (replace i image t) = replace i image t :=
  replacementFixed _ _ _ (replacementRemoves _ _ _ safe)

def bind (i : Nat) (t : Ty) : Option (Ty → Ty) :=
  if t = .var i then some id
  else if i ∈ free t then none else some (replace i t)

theorem bindingSound (i : Nat) (rhs : Ty) (σ : Ty → Ty) (success : bind i rhs = some σ) :
    σ (.var i) = σ rhs := by
  by_cases identity : rhs = .var i
  · rw [identity]
  · by_cases cycle : i ∈ free rhs
    · simp [bind,identity,cycle] at success
    · simp [bind,identity,cycle] at success
      subst σ
      simp [replace,replacementFixed _ _ _ cycle]

theorem rejectOccurs (i : Nat) (t : Ty) (different : t ≠ .var i) (occurs : i ∈ free t) :
    bind i t = none := by simp [bind,different,occurs]

def quantifiable (env : List Nat) (t : Ty) : List Nat :=
  (free t).filter (!env.contains ·)

theorem quantifiableIff (env : List Nat) (t : Ty) (i : Nat) :
    i ∈ quantifiable env t ↔ i ∈ free t ∧ i ∉ env := by
  simp [quantifiable]

theorem keepsCaptured (env : List Nat) (t : Ty) (i : Nat) (captured : i ∈ env) :
    i ∉ quantifiable env t := by
  intro member
  exact (quantifiableIff _ _ _).mp member |>.2 captured

def instantiate (sub : Nat → Ty) : Ty → Ty
  | .var i => sub i
  | .arr a b => .arr (instantiate sub a) (instantiate sub b)
  | .pair a b => .pair (instantiate sub a) (instantiate sub b)
  | .int => .int
  | .bool => .bool

theorem identityExercise :
    instantiate (fun _ => .int) (.arr (.var 0) (.var 0)) = .arr .int .int ∧
    instantiate (fun _ => .bool) (.arr (.var 0) (.var 0)) = .arr .bool .bool := by decide

theorem captureExercise :
    quantifiable [0] (.arr (.var 1) (.pair (.var 0) (.var 1))) = [1,1] := by decide

theorem selfApplicationExercise : bind 0 (.arr (.var 0) (.var 1)) = none := by
  apply rejectOccurs
  · intro h; cases h
  · simp [free]

abbrev Equation := Ty × Ty
abbrev Binding := Nat × Ty
def applyAll (bs : List Binding) (t : Ty) : Ty :=
  bs.foldl (fun tree (i,image) => replace i image tree) t

def solve : Nat → List Equation → Option (List Binding)
  | _, [] => some []
  | 0, _::_ => none
  | fuel+1, (a,b)::pending =>
    if a = b then solve fuel pending else
    let eliminate (i : Nat) (image : Ty) :=
      if i ∈ free image then none
      else
        let reduced := pending.map fun (l,r) => (replace i image l,replace i image r)
        (solve fuel reduced).map ((i,image)::·)
    match a,b with
    | .var i, image | image, .var i => eliminate i image
    | .arr l r,.arr x y | .pair l r,.pair x y => solve fuel ((l,x)::(r,y)::pending)
    | _,_ => none

def agrees (bs : List Binding) (eq : Equation) : Bool :=
  decide (applyAll bs eq.1 = applyAll bs eq.2)

def solveChecked (fuel : Nat) (pending : List Equation) : Option (List Binding) :=
  match solve fuel pending with
  | none => none
  | some bs => if pending.all (agrees bs) then some bs else none

theorem checkedSolution (fuel : Nat) (pending : List Equation) (bs : List Binding)
    (h : solveChecked fuel pending = some bs) (eq : Equation) (member : eq ∈ pending) :
    applyAll bs eq.1 = applyAll bs eq.2 := by
  unfold solveChecked at h
  cases computed : solve fuel pending with
  | none => simp [computed] at h
  | some result =>
    by_cases pass : pending.all (agrees result) = true <;> simp [computed,pass] at h
    subst bs
    have valid := List.all_eq_true.mp pass eq member
    simpa [agrees] using valid

theorem propagationExercise :
    solveChecked 8 [(.arr (.var 0) (.var 0),.arr .int (.var 1))] =
      some [(0,.int),(1,.int)] := by decide

#print axioms checkedSolution
#print axioms propagationExercise
#print axioms replacementRemoves
#print axioms replacementFixed
#print axioms replacementIdempotent
#print axioms bindingSound
#print axioms rejectOccurs
#print axioms quantifiableIff
#print axioms keepsCaptured
#print axioms identityExercise
#print axioms captureExercise
#print axioms selfApplicationExercise

end Inference

