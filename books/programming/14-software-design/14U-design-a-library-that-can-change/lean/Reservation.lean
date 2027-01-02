namespace Reservation

structure Booking where
  id : Nat
  room : Nat
  start : Nat
  finish : Nat

def clash (a b : Booking) : Bool :=
  (a.room == b.room) && decide (a.start < b.finish ∧ b.start < a.finish)

def fits (b : Booking) (old : List Booking) : Bool :=
  old.all (fun a => !(a.id == b.id || clash a b))

def invariant : List Booking → Bool
  | [] => true
  | a :: tail => fits a tail && invariant tail

def accept (b : Booking) (old : List Booking) : List Booking :=
  if fits b old then b :: old else old

theorem accept_preserves (b : Booking) (old : List Booking) (h : invariant old = true) :
    invariant (accept b old) = true := by
  cases hc : fits b old <;> simp [accept, hc, invariant, h]

theorem touching (a b : Booking) (h : a.finish = b.start) : clash a b = false := by
  simp [clash, h]

theorem different_room (a b : Booking) (h : a.room ≠ b.room) : clash a b = false := by
  have hb : (a.room == b.room) = false := by simp [h]
  simp [clash, hb]

theorem interior_rejected : fits ⟨2, 0, 9, 11⟩ [⟨1, 0, 0, 10⟩] = false := by decide
theorem duplicate_rejected : fits ⟨1, 1, 0, 10⟩ [⟨1, 0, 0, 10⟩] = false := by decide

#print axioms accept_preserves
#print axioms touching
#print axioms different_room
#print axioms interior_rejected
#print axioms duplicate_rejected

end Reservation
