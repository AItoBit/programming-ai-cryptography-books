import Std

namespace ReviewQueue

def start (arrival ready : Nat) : Nat := max arrival ready
def finish (arrival ready service : Nat) : Nat := start arrival ready + service
def wait (arrival ready : Nat) : Nat := start arrival ready - arrival
def rotation (position : Nat) : Nat := position % 2
def expertise (topic : Bool) : Nat := if topic then 1 else 0

theorem rotation_valid (position : Nat) : rotation position < 2 :=
  Nat.mod_lt _ (by decide)

theorem expertise_valid (topic : Bool) : expertise topic < 2 := by
  cases topic <;> decide

theorem start_after_arrival (arrival ready : Nat) : arrival ≤ start arrival ready :=
  Nat.le_max_left _ _

theorem start_after_previous_finish (arrival ready : Nat) : ready ≤ start arrival ready :=
  Nat.le_max_right _ _

theorem service_duration (arrival ready service : Nat) :
    finish arrival ready service - start arrival ready = service := by
  unfold finish
  omega

theorem flow_balance (arrival ready service : Nat) :
    finish arrival ready service = arrival + wait arrival ready + service := by
  have h := start_after_arrival arrival ready
  unfold finish wait
  omega

theorem wait_zero_if_ready (arrival ready : Nat) (h : ready ≤ arrival) :
    wait arrival ready = 0 := by
  simp [wait, start, Nat.max_eq_left h]

theorem wait_exact_if_busy (arrival ready : Nat) (h : arrival ≤ ready) :
    wait arrival ready = ready - arrival := by
  simp [wait, start, Nat.max_eq_right h]

theorem rotation_pair (position : Nat) :
    rotation (2 * position) = 0 ∧ rotation (2 * position + 1) = 1 := by
  unfold rotation
  omega

def waits (schedule : List (Nat × Nat)) : List Nat :=
  schedule.map fun (arrival, ready) => wait arrival ready

theorem empty_waits : waits [] = [] := rfl

theorem hand_example :
    waits [(0, 0), (0, finish 0 0 4), (1, 0)] = [0, 4, 0] ∧
    waits [(0, 0), (0, 0), (1, finish 0 0 4)] = [0, 0, 3] := by decide

def addLoad (loads : Nat × Nat) (reviewer : Bool) : Nat × Nat :=
  if reviewer then (loads.1, loads.2 + 1) else (loads.1 + 1, loads.2)

theorem load_conserved (loads : Nat × Nat) (reviewer : Bool) :
    (addLoad loads reviewer).1 + (addLoad loads reviewer).2 = loads.1 + loads.2 + 1 := by
  cases reviewer <;> simp [addLoad] <;> omega

structure Request where
  arrival : Nat
  topic : Bool
  specialist : Nat
  generalist : Nat

def selectReviewer (rotate : Bool) (position : Nat) (topic : Bool) : Bool :=
  if rotate then rotation position == 1 else topic

def schedule (rotate : Bool) (position : Nat) (ready : Nat × Nat) :
    List Request → List (Bool × Nat × Nat)
  | [] => []
  | job :: rest =>
    let reviewer := selectReviewer rotate position job.topic
    let available := if reviewer then ready.2 else ready.1
    let begin := start job.arrival available
    let service := if reviewer == job.topic then job.specialist else job.generalist
    let doneAt := finish job.arrival available service
    let next := if reviewer then (ready.1, doneAt) else (doneAt, ready.2)
    (reviewer, begin, doneAt) :: schedule rotate (position + 1) next rest

theorem schedule_conserves (rotate : Bool) (jobs : List Request) (position : Nat)
    (ready : Nat × Nat) : (schedule rotate position ready jobs).length = jobs.length := by
  induction jobs generalizing position ready with
  | nil => rfl
  | cons job rest ih => simp [schedule, ih]

def exampleRequests : List Request :=
  [⟨0, false, 4, 9⟩, ⟨0, false, 4, 9⟩, ⟨1, true, 4, 9⟩]

theorem full_hand_trace :
    schedule false 0 (0, 0) exampleRequests = [(false, 0, 4), (false, 4, 8), (true, 1, 5)] ∧
    schedule true 0 (0, 0) exampleRequests = [(false, 0, 4), (true, 0, 9), (false, 4, 13)] := by
  decide

theorem full_idle_trace :
    schedule false 0 (0, 0) [⟨19, true, 2, 5⟩] = [(true, 19, 21)] := by
  decide

def alternatingRequests : List Request :=
  [⟨0, false, 2, 7⟩, ⟨1, true, 2, 7⟩, ⟨2, false, 2, 7⟩, ⟨3, true, 2, 7⟩]

theorem alternating_trace :
    schedule false 0 (0, 0) alternatingRequests =
      [(false, 0, 2), (true, 1, 3), (false, 2, 4), (true, 3, 5)] ∧
    schedule true 0 (0, 0) alternatingRequests =
      [(false, 0, 2), (true, 1, 3), (false, 2, 4), (true, 3, 5)] := by
  decide

#print axioms schedule_conserves
#print axioms full_hand_trace
#print axioms full_idle_trace
#print axioms alternating_trace
#print axioms rotation_valid
#print axioms expertise_valid
#print axioms start_after_arrival
#print axioms start_after_previous_finish
#print axioms service_duration
#print axioms flow_balance
#print axioms wait_zero_if_ready
#print axioms wait_exact_if_busy
#print axioms rotation_pair
#print axioms empty_waits
#print axioms hand_example
#print axioms load_conserved

end ReviewQueue
