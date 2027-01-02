import Std

namespace LegacyLedger

def rounded (numerator : Nat) : Nat := (numerator + 5000) / 10000

def quote (credit : Bool) (cents bps : Nat) : Int :=
  let magnitude : Int := Int.ofNat (rounded (cents * bps))
  if credit then -magnitude else magnitude

theorem rounding_split (n : Nat) :
    rounded n = n / 10000 + (if n % 10000 < 5000 then 0 else 1) := by
  unfold rounded
  split <;> omega

theorem credit_reverses (cents bps : Nat) :
    quote true cents bps = -quote false cents bps := rfl

def trimMemo : List Char → List Char
  | [] => []
  | ch :: rest =>
    match trimMemo rest with
    | [] => if ch == ' ' then [] else [ch]
    | x :: xs => ch :: x :: xs

theorem spaces_empty (n : Nat) : trimMemo (List.replicate n ' ') = [] := by
  induction n with
  | zero => rfl
  | succ n ih => simp [List.replicate_succ, trimMemo, ih]

theorem pad_preserves (memo : List Char) (n : Nat) :
    trimMemo (memo ++ List.replicate n ' ') = trimMemo memo := by
  induction memo with
  | nil => exact spaces_empty n
  | cons ch rest ih => simp [trimMemo, ih]

structure Receipt where
  raw : List Char
  charge : Int
  deriving DecidableEq

abbrev Journal := Nat → Option Receipt

def write (s : Journal) (id : Nat) (receipt : Receipt) : Journal :=
  fun other => if other = id then some receipt else s other

def post (s : Journal) (id : Nat) (receipt : Receipt) : Option Journal :=
  match s id with
  | none => some (write s id receipt)
  | some previous => if previous = receipt then some s else none

theorem inserted_at_key (s : Journal) (id : Nat) (value : Receipt) :
    write s id value id = some value := by simp [write]

theorem replay_after_insert (s : Journal) (id : Nat) (value : Receipt) :
    post (write s id value) id value = some (write s id value) := by
  simp [post, inserted_at_key]

theorem conflict_refused (s : Journal) (id : Nat) (old new : Receipt)
    (changed : old ≠ new) : post (write s id old) id new = none := by
  simp [post, inserted_at_key, changed]

theorem half_pair :
    quote false 101 5000 = 51 ∧ quote true 101 5000 = -51 := by decide

theorem below_half_credit : quote true 1 4999 = 0 := by decide

theorem alias_solution :
    trimMemo ("BOOKS ".toList) = trimMemo ("BOOKS".toList) := by decide

#print axioms rounding_split
#print axioms credit_reverses
#print axioms spaces_empty
#print axioms pad_preserves
#print axioms inserted_at_key
#print axioms replay_after_insert
#print axioms conflict_refused
#print axioms half_pair
#print axioms below_half_credit
#print axioms alias_solution

end LegacyLedger
