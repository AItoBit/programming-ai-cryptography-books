namespace Broker

structure Queue where
  front : List Nat
  back : List Nat

def logical (q : Queue) : List Nat := q.front ++ q.back.reverse
def push (q : Queue) (n : Nat) : Queue := ⟨q.front, n :: q.back⟩
def restore (saved : List Nat) : Queue := ⟨saved, []⟩
def take (q : Queue) : Option (Nat × Queue) :=
  match q.front with
  | n :: rest => some (n, ⟨rest, q.back⟩)
  | [] =>
    match q.back.reverse with
    | [] => none
    | n :: rest => some (n, ⟨rest, []⟩)

def viewTake (xs : List Nat) : Option (Nat × List Nat) :=
  match xs with
  | [] => none
  | n :: rest => some (n, rest)

theorem push_view (q : Queue) (n : Nat) : logical (push q n) = logical q ++ [n] := by
  simp [push, logical, List.append_assoc]

theorem take_view (q : Queue) :
    (take q).map (fun z => (z.1, logical z.2)) = viewTake (logical q) := by
  cases q with
  | mk f back =>
    cases f with
    | nil => cases h : back.reverse <;> simp [take, logical, viewTake, h]
    | cons n rest => simp [take, logical, viewTake]

theorem checkpoint_view (q : Queue) : logical (restore (logical q)) = logical q := by
  simp [logical, restore]

theorem recovered_cut : logical (restore [20]) = [20] ∧
    (take (restore [20])).map (fun z => (z.1, logical z.2)) = some (20, []) := by
  decide

theorem duplicate_items : logical (push (restore [9,4]) 9) = [9,4,9] := by decide

theorem empty_take : (take (restore [])).isNone = true := rfl

#print axioms push_view
#print axioms take_view
#print axioms checkpoint_view
#print axioms recovered_cut
#print axioms duplicate_items
#print axioms empty_take

end Broker
