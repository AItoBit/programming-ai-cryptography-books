import Series32.Matrix
namespace Series32.Evidence
open Matrix

-- 4.1. These are logical loads, not DRAM transactions.
def reads (m k n w : Nat) : Nat × Nat :=
  (2*m*k*n, m*k*blocks n w + k*n*blocks m w)

theorem edge_counts : reads 17 19 21 16 = (13566, 1444) := by decide
theorem full_counts : reads 16 16 16 16 = (8192, 512) := by decide

-- 4.2. Duration data are encoded as exact integers, not binary floats.
def ins (a : Nat) : List Nat → List Nat
  | [] => [a]
  | x::xs => if a ≤ x then a::x::xs else x::ins a xs

def median7 (xs : List Nat) : Option Nat :=
  if xs.length = 7 then (xs.foldr ins [])[3]? else none

theorem synthetic :
    median7 [10,11,12,13,14,15,16] = some 13 ∧
    median7 [11,10,5,6,7,8,9] = some 8 ∧ 13*1000 = 1625*8 := by decide

-- 4.3. Each integer represents one whole batch in nanoseconds.
def direct := [91285468,91086562,91745884,96013593,84754323,85027448,88356510]
def shared := [42281770,41970104,40041718,40260728,40989947,39691510,43118958]
def success (xs ys : List Nat) : Bool :=
  xs.length == 7 && ys.length == 7 && (xs.zip ys).all (fun p => p.2 > 0 && p.2 < p.1)

theorem measured :
    median7 direct = some 91086562 ∧ median7 shared = some 40989947 ∧
    success direct shared = true := by decide

-- 5.1. Stop at the first failure. A checked prefix is represented explicitly.
inductive Stage where
  | compiler | hardware | tools | build | correctness | mem | sync | race | timing | summary | replay
  deriving DecidableEq, Repr

def firstFailure : List (Stage × Bool) → Option Stage
  | [] => none
  | (s,false)::_ => some s
  | (_,true)::rest => firstFailure rest

theorem preserves_failure (xs : List (Stage × Bool)) :
    firstFailure ((.build,true)::(.correctness,false)::xs) = some .correctness := rfl

-- 5.2. A complete list of successful diagnostics is necessary to release a run.
def clean (mem sync race : Bool) := mem && sync && race
theorem all_three (a b c : Bool) :
    clean a b c = true ↔ a = true ∧ b = true ∧ c = true := by
  cases a <;> cases b <;> cases c <;> decide

-- 5.3. A successful prefix alone cannot be published as a complete report.
def required : List Stage := [.compiler,.hardware,.tools,.build,.correctness,
                               .mem,.sync,.race,.timing,.summary,.replay]
def publish (events : List (Stage × Bool)) : Bool :=
  decide (events.map Prod.fst = required) && (firstFailure events).isNone

theorem release_needs_complete_log (events : List (Stage × Bool))
    (h : publish events = true) :
    events.map Prod.fst = required ∧ firstFailure events = none := by
  simpa [publish] using h

theorem reject_short : publish [(.build,true),(.correctness,true)] = false := by decide
theorem accept_mock : publish (required.map (fun s => (s,true))) = true := by decide
end Series32.Evidence

