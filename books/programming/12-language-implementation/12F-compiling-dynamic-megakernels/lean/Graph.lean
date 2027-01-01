namespace Graph

structure Task where
  id : Nat
  deps : List Nat

def scheduleOK (done : List Nat) : List Task → Bool
  | [] => true
  | task :: rest => !done.contains task.id &&
      (task.deps.all (fun p => done.contains p) && scheduleOK (task.id :: done) rest)

theorem legal_head (done : List Nat) (t : Task) (ts : List Task)
    (h : scheduleOK done (t :: ts) = true) :
    t.deps.all (fun p => done.contains p) = true := by
  simp only [scheduleOK, Bool.and_eq_true] at h
  exact h.2.1

theorem legal_tail (done : List Nat) (t : Task) (ts : List Task)
    (h : scheduleOK done (t :: ts) = true) :
    scheduleOK (t.id :: done) ts = true := by
  simp only [scheduleOK, Bool.and_eq_true] at h
  exact h.2.2

def word (x : Nat) : Nat := x % (2 ^ 32)
def node (r c : Nat) (parents : List Nat) : Nat :=
  word (17 * r + c + parents.foldl (· + ·) 0)

def diamond : List Task := [⟨1, []⟩, ⟨2, [1]⟩, ⟨3, [1]⟩, ⟨0, [2, 3]⟩, ⟨4, [0, 2]⟩]

theorem diamond_legal : scheduleOK [] diamond = true := by decide
theorem forward_parent_rejected : scheduleOK [] [⟨0,[1]⟩, ⟨1,[]⟩] = false := by decide

theorem diamond_column_zero :
    let a := node 1 0 []
    let b := node 2 0 [a]
    let c := node 3 0 [a]
    let d := node 0 0 [b,c]
    let e := node 4 0 [d,b]
    [d,a,b,c,e] = [119,17,51,68,238] := by decide

def blocks128 (width : Nat) : Nat := (width + 127) / 128
theorem irregular_width : blocks128 257 = 3 := by decide

theorem saved_launches_budget (cost repeats : Nat) :
    (repeats + 1) * cost = cost + repeats * cost := by
  simp [Nat.add_mul, Nat.add_comm]

theorem saved_twenty_runs : (7 - 1) * 20 = (120 : Nat) := by decide

#print axioms legal_head
#print axioms legal_tail
#print axioms diamond_legal
#print axioms forward_parent_rejected
#print axioms diamond_column_zero
#print axioms irregular_width
#print axioms saved_launches_budget
#print axioms saved_twenty_runs

end Graph
