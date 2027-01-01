namespace TracingHeap

inductive Reach (edge : Nat → Nat → Prop) (root : Nat) : Nat → Prop
  | start : Reach edge root root
  | step {a b} : Reach edge root a → edge a b → Reach edge root b

theorem containsReachable (edge : Nat → Nat → Prop) (root : Nat) (marked : Nat → Prop)
    (seed : marked root) (closed : ∀ a b, marked a → edge a b → marked b)
    (node : Nat) (reachable : Reach edge root node) : marked node := by
  induction reachable with
  | start => exact seed
  | step _ arc previous => exact closed _ _ previous arc

def sweep (marked : Nat → Bool) (active : List Nat) : List Nat :=
  active.filter marked

theorem sweepExactlyMarked (marked : Nat → Bool) (active : List Nat) (x : Nat) :
    x ∈ sweep marked active ↔ x ∈ active ∧ marked x = true := by
  simp [sweep]

theorem sweepPreserves (edge : Nat → Nat → Prop) (root : Nat)
    (marked : Nat → Bool) (active : List Nat)
    (seed : marked root = true) (closed : ∀ a b, marked a = true → edge a b → marked b = true)
    (x : Nat) (present : x ∈ active) (reachable : Reach edge root x) :
    x ∈ sweep marked active :=
  (sweepExactlyMarked marked active x).2
    ⟨present, containsReachable edge root (fun k => marked k = true) seed closed x reachable⟩

def markOnce (marked : List Nat) (x : Nat) : List Nat :=
  if marked.contains x then marked else x :: marked

theorem markingTwice (marked : List Nat) (x : Nat) :
    markOnce (markOnce marked x) x = markOnce marked x := by
  unfold markOnce
  by_cases h : x ∈ marked <;> simp [h]

def grow (edges : List (Nat × Nat)) (marked : List Nat) : List Nat :=
  edges.foldl (fun seen (a,b) => if seen.contains a then markOnce seen b else seen) marked

def scan (edges : List (Nat × Nat)) : Nat → List Nat → List Nat
  | 0, marked => marked
  | fuel+1, marked => scan edges fuel (grow edges marked)

def rings : List (Nat × Nat) := [(0,1),(0,1),(1,0),(2,3),(3,2)]

theorem exerciseCycles :
    sweep ((scan rings 4 [0]).contains ·) [0,1,2,3] = [0,1] ∧
    sweep ((scan rings 4 []).contains ·) [0,1,2,3] = [] := by decide

theorem exerciseDuplicate :
    markOnce (markOnce [] 1) 1 = [1] := by decide

theorem exerciseSweepBoundary :
    sweep (fun _ => false) ([] : List Nat) = [] ∧
    sweep (fun _ => false) [0,1,2,3] = [] ∧
    sweep (fun _ => true) [0,1,2,3] = [0,1,2,3] := by decide

def validateGraph (active : List Nat) (edges : List (Nat × Nat)) : Bool :=
  active.all (· < 256) && edges.all (fun (a,b) => active.contains a && active.contains b)

def checkedSweep (active : List Nat) (edges : List (Nat × Nat))
    (marked : Nat → Bool) : Option (List Nat) :=
  if validateGraph active edges then some (sweep marked active) else none

theorem exerciseInvalidEdge : checkedSweep [1] [(1,256)] (fun _ => false) = none := by decide

#print axioms exerciseInvalidEdge
#print axioms containsReachable
#print axioms sweepExactlyMarked
#print axioms sweepPreserves
#print axioms markingTwice
#print axioms exerciseCycles
#print axioms exerciseDuplicate
#print axioms exerciseSweepBoundary
end TracingHeap
