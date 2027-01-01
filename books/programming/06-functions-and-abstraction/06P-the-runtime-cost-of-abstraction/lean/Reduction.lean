namespace RuntimeAbstraction

def transform (x : Nat) : Nat := 3*x+1

def gather (f : Nat → Nat) (threshold : Nat) : List Nat → List Nat
  | [] => []
  | x :: xs => if x < threshold then f x :: gather f threshold xs else gather f threshold xs

def reduce : List Nat → Nat
  | [] => 0
  | x :: xs => x + reduce xs

def streamed (f : Nat → Nat) (threshold : Nat) (xs : List Nat) (acc : Nat) : Nat :=
  match xs with
  | [] => acc
  | x :: rest =>
    streamed f threshold rest (if x < threshold then acc + f x else acc)

theorem accumulatorInvariant (f : Nat → Nat) (threshold : Nat) (xs : List Nat) (acc : Nat) :
    streamed f threshold xs acc = acc + reduce (gather f threshold xs) := by
  induction xs generalizing acc with
  | nil => simp [streamed, gather, reduce]
  | cons x xs ih =>
    by_cases hit : x < threshold
    · simp only [streamed, if_pos hit, ih, gather, reduce, Nat.add_assoc]
    · simp only [streamed, if_neg hit, ih, gather]

theorem streamingMatchesMaterialization (f : Nat → Nat) (threshold : Nat) (xs : List Nat) :
    streamed f threshold xs 0 = reduce (gather f threshold xs) := by
  rw [accumulatorInvariant, Nat.zero_add]

theorem callbackMatches (f : Nat → Nat) (threshold : Nat) (xs : List Nat)
    (agrees : ∀ x, f x = transform x) :
    streamed f threshold xs 0 = streamed transform threshold xs 0 := by
  rw [show f = transform from funext agrees]

theorem retainedLengthBound (f : Nat → Nat) (threshold : Nat) (xs : List Nat) :
    (gather f threshold xs).length ≤ xs.length := by
  induction xs with
  | nil => exact Nat.le_refl 0
  | cons x xs ih =>
    by_cases hit : x < threshold
    · simp only [gather, if_pos hit, List.length_cons]
      exact Nat.succ_le_succ ih
    · simp only [gather, if_neg hit, List.length_cons]
      exact Nat.le_trans ih (Nat.le_succ _)

theorem sumBound (threshold : Nat) (xs : List Nat) (bounds : ∀ x ∈ xs, x ≤ 4095) :
    reduce (gather transform threshold xs) ≤ xs.length * 12286 := by
  induction xs with
  | nil => exact Nat.le_refl 0
  | cons x xs ih =>
    have rest : ∀ y ∈ xs, y ≤ 4095 := fun y hy => bounds y (List.mem_cons_of_mem x hy)
    have current : x ≤ 4095 := bounds x List.mem_cons_self
    have transformed : transform x ≤ 12286 := by unfold transform; omega
    have tailBound := ih rest
    simp only [List.length_cons, Nat.succ_mul]
    by_cases hit : x < threshold
    · simp only [gather, if_pos hit, reduce]
      omega
    · simp only [gather, if_neg hit]
      omega

theorem boundedInputsFit (threshold : Nat) (xs : List Nat)
    (bounds : ∀ x ∈ xs, x ≤ 4095) (size : xs.length ≤ 2000000) :
    streamed transform threshold xs 0 < 2^64 := by
  rw [streamingMatchesMaterialization]
  calc
    _ ≤ xs.length * 12286 := sumBound threshold xs bounds
    _ ≤ 2000000 * 12286 := Nat.mul_le_mul_right 12286 size
    _ < 2^64 := by decide

def reservationEvents (fresh : Bool) (samples : Nat) : Nat :=
  if fresh then samples else min 1 samples

theorem exerciseHandCalculation :
    gather transform 3 [0,1,2,3,4095] = [1,4,7] ∧
    streamed transform 3 [0,1,2,3,4095] 0 = 12 ∧
    streamed transform 4096 [2459,2293,3211,3989,692] 0 = (37937 : Nat) := by decide

theorem exercise32BitBound :
    2000000 * transform 4095 = 24572000000 ∧
    (2 : Nat)^32 ≤ 2000000 * transform 4095 := by decide

theorem exerciseEmptyAndRejects (f : Nat → Nat) (xs : List Nat) :
    streamed f 4096 [] 0 = 0 ∧ streamed f 0 xs 0 = 0 := by
  constructor
  · rfl
  · induction xs with
    | nil => rfl
    | cons x xs ih => simpa [streamed] using ih

theorem exerciseReservationModel (samples : Nat) (positive : 0 < samples) :
    reservationEvents true samples = samples ∧ reservationEvents false samples = 1 := by
  simp [reservationEvents, Nat.min_eq_left positive]

#print axioms accumulatorInvariant
#print axioms streamingMatchesMaterialization
#print axioms callbackMatches
#print axioms retainedLengthBound
#print axioms sumBound
#print axioms boundedInputsFit
#print axioms exerciseHandCalculation
#print axioms exercise32BitBound
#print axioms exerciseEmptyAndRejects
#print axioms exerciseReservationModel
end RuntimeAbstraction
