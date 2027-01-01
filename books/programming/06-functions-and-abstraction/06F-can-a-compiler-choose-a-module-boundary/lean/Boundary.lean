namespace ModuleBoundary

inductive Node where
  | decode | normalize | index | lookup | combine | format
  deriving DecidableEq, Repr

open Node

structure Edge where
  source : Node
  target : Node
  changes : Nat
  calls : Nat

def weight (e : Edge) : Nat := 20 * e.changes + e.calls / 16

def cut (left : Node → Bool) : List Edge → Nat
  | [] => 0
  | e :: es =>
    (if left e.source != left e.target then weight e else 0) + cut left es

theorem disagreeComplement (a b : Bool) : ((!a) != (!b)) = (a != b) := by
  cases a <;> cases b <;> rfl

theorem cutComplement (left : Node → Bool) (es : List Edge) :
    cut (fun n => !left n) es = cut left es := by
  induction es with
  | nil => rfl
  | cons e es ih =>
    simp only [cut, ih, disagreeComplement]

def selected (a b : Node) (n : Node) : Bool :=
  n == decode || n == a || n == b

def tail : List Node := [normalize, index, lookup, combine, format]

def choicesFrom : List Node → List (Node × Node)
  | [] => []
  | a :: rest => (rest.map fun b => (a, b)) ++ choicesFrom rest

def measuredEdges : List Edge :=
  [⟨decode, normalize, 0, 200⟩, ⟨decode, lookup, 4, 255⟩,
   ⟨decode, format, 1, 0⟩, ⟨normalize, index, 3, 200⟩,
   ⟨index, combine, 0, 145⟩, ⟨lookup, combine, 0, 145⟩,
   ⟨lookup, format, 3, 110⟩, ⟨combine, format, 2, 110⟩]

theorem exerciseWeight : weight ⟨decode, lookup, 4, 255⟩ = 95 := by decide

theorem examineAll {α : Type} (test : α → Bool) (xs : List α)
    (passed : xs.all test = true) (x : α) (member : x ∈ xs) : test x = true := by
  induction xs with
  | nil => simp at member
  | cons head rest ih =>
    simp only [List.all_cons, Bool.and_eq_true, List.mem_cons] at passed member
    rcases member with equal | other
    · subst x
      exact passed.1
    · exact ih passed.2 other

theorem allCandidateScores :
    (choicesFrom tail).length = 10 ∧
    (choicesFrom tail).all (fun (a,b) => decide (67 ≤ cut (selected a b) measuredEdges)) = true := by
  decide

theorem exerciseMinimum (a b : Node) (candidate : (a,b) ∈ choicesFrom tail) :
    cut (selected lookup format) measuredEdges ≤ cut (selected a b) measuredEdges := by
  have best : cut (selected lookup format) measuredEdges = 67 := by decide
  have certified := examineAll (fun (choice : Node × Node) =>
      decide (67 ≤ cut (selected choice.1 choice.2) measuredEdges))
    (choicesFrom tail) allCandidateScores.2 (a,b) candidate
  rw [best]
  exact of_decide_eq_true certified

def rebuilds (left : Node → Bool) (edited : List Node) : Nat :=
  (if edited.any left then 1 else 0) + (if edited.any (fun n => !left n) then 1 else 0)

theorem rebuildComplement (left : Node → Bool) (edited : List Node) :
    rebuilds (fun n => !left n) edited = rebuilds left edited := by
  simp [rebuilds, Bool.not_not, Nat.add_comm]

def heldOut : List (List Node) :=
  [[decode, lookup], [combine, format], [index, normalize], [decode, lookup, format],
   [combine], [decode, index]]

theorem exerciseHoldout :
    (heldOut.map (rebuilds (selected normalize index))).sum = 8 ∧
    (heldOut.map (rebuilds (selected lookup format))).sum = 8 := by decide

def word (n : Nat) : Nat := n % (2^64)

def evaluate (input : Nat) : Node → Nat
  | decode => uDecode
  | normalize => uNormalize
  | index => uIndex
  | lookup => uLookup
  | combine => uCombine
  | format => word (17 * input + 6) ^^^ uCombine ^^^ uLookup
where
  uDecode := word (3 * input + 15)
  uNormalize := word (5 * input + 10) ^^^ word (3 * input + 15)
  uIndex := word (7 * input + 8) ^^^ (word (5 * input + 10) ^^^ word (3 * input + 15))
  uLookup := word (11 * input + 9) ^^^ word (3 * input + 15)
  uCombine :=
    word (13 * input + 5) ^^^ (word (11 * input + 9) ^^^ word (3 * input + 15)) ^^^
    (word (7 * input + 8) ^^^ (word (5 * input + 10) ^^^ word (3 * input + 15)))

def route (left : Node → Bool) (l r : Node → Nat) (name : Node) : Nat :=
  if left name then l name else r name

theorem layoutAgrees (left : Node → Bool) (l r expected : Node → Nat)
    (lCorrect : ∀ n, left n = true → l n = expected n)
    (rCorrect : ∀ n, left n = false → r n = expected n)
    (n : Node) : route left l r n = expected n := by
  unfold route
  cases label : left n with
  | false => simpa [label] using rCorrect n label
  | true => simpa [label] using lCorrect n label

def roots : Nat → Node
  | 0 => index
  | 1 => combine
  | _ => format

def workload (count seed mode : Nat) : Nat :=
  word (((List.range count).map (fun i =>
    evaluate (3*i + seed) (roots (if mode == 3 then i % 3 else mode)))).sum)

theorem workloadEmpty (seed mode : Nat) : workload 0 seed mode = 0 := by rfl

theorem exerciseWorkload :
    workload 1 3 0 = 28 ∧ workload 1 3 1 = 2 ∧ workload 1 3 2 = 9 := by
  decide

#print axioms cutComplement
#print axioms rebuildComplement
#print axioms exerciseWeight
#print axioms allCandidateScores
#print axioms exerciseMinimum
#print axioms exerciseHoldout
#print axioms layoutAgrees
#print axioms workloadEmpty
#print axioms exerciseWorkload
end ModuleBoundary
