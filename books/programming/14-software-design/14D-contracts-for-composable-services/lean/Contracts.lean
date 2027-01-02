namespace Contracts

inductive Outcome where | ack | drop | lost

def applyOnce (remembered : Bool) (count : Nat) : Bool × Nat :=
  if remembered then (true, count) else (true, count + 1)

theorem replay_idempotent (remembered : Bool) (count : Nat) :
    let first := applyOnce remembered count
    applyOnce first.1 first.2 = first := by
  cases remembered <;> rfl

def acknowledged : Nat → List Outcome → Bool
  | 0, _ => false
  | _ + 1, [] => false
  | _ + 1, .ack :: _ => true
  | n + 1, _ :: tail => acknowledged n tail

theorem with_ack_in_budget (history : List Outcome) (n : Nat) (h : history.length < n) :
    acknowledged n (history ++ [.ack]) = true := by
  induction history generalizing n with
  | nil => cases n <;> simp_all [acknowledged]
  | cons head tail ih =>
    cases n with
    | zero => simp at h
    | succ k =>
      have hk : tail.length < k := by simpa using h
      cases head <;> simp [acknowledged, ih k hk]

theorem composed_ack (a b : List Outcome) (n : Nat) (ha : a.length < n) (hb : b.length < n) :
    (acknowledged n (a ++ [.ack]) && acknowledged n (b ++ [.ack])) = true := by
  simp [with_ack_in_budget a n ha, with_ack_in_budget b n hb]

theorem loss_not_completion : acknowledged 2 [.lost, .lost] = false := rfl
theorem late_ack_rejected : acknowledged 1 [.drop, .ack] = false := rfl
theorem limit_ack_succeeds : acknowledged 3 [.lost, .drop, .ack] = true := rfl

#print axioms replay_idempotent
#print axioms with_ack_in_budget
#print axioms composed_ack
#print axioms loss_not_completion
#print axioms late_ack_rejected
#print axioms limit_ack_succeeds

end Contracts
