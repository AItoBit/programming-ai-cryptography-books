import Init

namespace Portability

def observations (shapes configs repetitions : Nat) : Nat := shapes * configs * repetitions

theorem exercise1_budget :
    observations 3 6 5 = 90 ∧ observations 3 6 9 = 162 ∧
      observations 3 6 (5 + 9) = 252 := by decide

def slot (stride col : Nat) : Nat := col % stride
def chunk (stride col : Nat) : Nat := col / stride

theorem reconstruct (stride col : Nat) :
    stride * chunk stride col + slot stride col = col := by
  simpa [chunk, slot, Nat.add_comm] using Nat.mod_add_div col stride

theorem in_slot (stride col : Nat) (hs : 0 < stride) :
    slot stride col < stride := Nat.mod_lt _ hs

theorem unique_chunk_slot (stride c s col : Nat) (hs : s < stride)
    (hcol : stride * c + s = col) :
    chunk stride col = c ∧ slot stride col = s := by
  subst col
  rw [Nat.add_comm]
  simp [chunk, slot, Nat.add_mul_div_left, Nat.add_mul_mod_self_left, hs,
    Nat.div_eq_of_lt hs, Nat.mod_eq_of_lt hs, show 0 < stride from Nat.zero_lt_of_lt hs]

theorem cuda_lane_unroll (threads unroll col : Nat) :
    threads * (slot (threads * unroll) col / threads) +
      (slot (threads * unroll) col % threads) = slot (threads * unroll) col :=
  reconstruct threads (slot (threads * unroll) col)

theorem cuda_unroll_in_range (threads unroll col : Nat) (ht : 0 < threads)
    (hu : 0 < unroll) : slot (threads * unroll) col / threads < unroll := by
  apply (Nat.div_lt_iff_lt_mul ht).2
  calc
    slot (threads * unroll) col < threads * unroll := in_slot _ _ (Nat.mul_pos ht hu)
    _ = unroll * threads := Nat.mul_comm _ _

theorem fixture_bound : 4097 * 11 < 16777216 := by decide

def exactSum : List Int → Int
  | [] => 0
  | x :: xs => x + exactSum xs

theorem exactSum_append (xs ys : List Int) :
    exactSum (xs ++ ys) = exactSum xs + exactSum ys := by
  induction xs with
  | nil => simp [exactSum]
  | cons x xs ih => simp [exactSum, ih, Int.add_assoc]

theorem exactSum_permutation {xs ys : List Int} (h : List.Perm xs ys) :
    exactSum xs = exactSum ys := by
  induction h with
  | nil => rfl
  | cons x _ ih => simp [exactSum, ih]
  | swap x y tail => simp only [exactSum]; omega
  | trans _ _ left right => exact left.trans right

theorem exactSum_blocks (blocks : List (List Int)) :
    exactSum (blocks.map exactSum) = exactSum blocks.flatten := by
  induction blocks with
  | nil => rfl
  | cons block rest ih =>
    simp only [List.map_cons, exactSum, List.flatten_cons, exactSum_append, ih]

def near (a b : Nat) : Bool := 100 * max a b ≤ 102 * min a b

def order (a b : Nat) : Option Bool :=
  if near a b then none else some (a < b)

def pair (a b c d : Nat) : Option Bool := do
  let x ← order a b
  let y ← order c d
  pure (x != y)

def pairCounts (pairs : List (Option Bool)) : Nat × Nat :=
  (pairs.countP Option.isSome, pairs.countP (· == some true))

theorem reversal_count_le (pairs : List (Option Bool)) :
    (pairCounts pairs).2 ≤ (pairCounts pairs).1 := by
  induction pairs with
  | nil => decide
  | cons x xs ih =>
    cases x with
    | none => simpa [pairCounts, List.countP_cons] using ih
    | some b => cases b <;> simp [pairCounts, List.countP_cons] at ih ⊢ <;> omega

theorem symmetric_pair (a b c d : Nat) : pair a b c d = pair c d a b := by
  unfold pair
  cases h : order a b <;> cases g : order c d <;> simp
  next x y => cases x <;> cases y <;> decide

theorem exercise2_near_tie :
    pairCounts [pair 100 101 200 150, pair 100 200 200 100, pair 101 200 150 100] =
      (2, 2) := by decide

def pairsOf (xs : List (Nat × Nat)) : List (Option Bool) :=
  match xs with
  | [] => []
  | x :: tail => tail.map (fun y => pair x.1 y.1 x.2 y.2) ++ pairsOf tail

def fixture : List (Nat × Nat) :=
  [(1004,6004), (2004,5004), (3004,4004), (4004,3004), (5004,2004), (6004,1004)]

theorem exercise3_fixture :
    (pairsOf fixture).length = 15 ∧ pairCounts (pairsOf fixture) = (15, 15) := by decide

def difference (transferred localTime : Nat) : Int := (transferred : Int) - (localTime : Int)

theorem gap_negative_iff (transferred localTime : Nat) :
    difference transferred localTime < 0 ↔ transferred < localTime := by
  unfold difference
  omega

theorem exercise4_negative_holdout : difference 800 1004 = -204 := by decide

structure TraceDevice where
  name : String
  arch : String
  device : String
  driver : String
  run : String
  deriving DecidableEq

def pairedDevices (cudaSource cudaTarget tritonSource tritonTarget : TraceDevice) : Bool :=
  decide (cudaSource = tritonSource ∧ cudaTarget = tritonTarget ∧
    cudaSource.device ≠ cudaTarget.device ∧ cudaSource.arch ≠ cudaTarget.arch ∧
    cudaSource.run ≠ cudaTarget.run)

theorem pairedDevices_spec (cs ct ts tt : TraceDevice) :
    pairedDevices cs ct ts tt = true ↔
      cs = ts ∧ ct = tt ∧ cs.device ≠ ct.device ∧ cs.arch ≠ ct.arch ∧ cs.run ≠ ct.run := by
  simp [pairedDevices]

theorem wrong_device_pair_rejected (cs ct ts tt : TraceDevice) (h : ct.device ≠ tt.device) :
    pairedDevices cs ct ts tt = false := by
  apply Bool.eq_false_iff.mpr
  intro accepted
  have same := ((pairedDevices_spec cs ct ts tt).mp accepted).2.1
  exact h (congrArg TraceDevice.device same)

end Portability

namespace Portability

def pays (cost imported retuned n : Nat) : Prop :=
  cost + n * retuned < n * imported

def firstWin (cost imported retuned : Nat) : Option Nat :=
  if retuned < imported then some (cost / (imported - retuned) + 1) else none

theorem noSaving {cost imported retuned n : Nat} (h : imported ≤ retuned) :
    ¬pays cost imported retuned n := by
  unfold pays
  have := Nat.mul_le_mul_left n h
  omega

theorem win_iff {cost imported retuned n : Nat} (h : retuned < imported) :
    pays cost imported retuned n ↔ cost / (imported - retuned) + 1 ≤ n := by
  change cost + n * retuned < n * imported ↔ cost / (imported - retuned) < n
  rw [Nat.div_lt_iff_lt_mul (Nat.sub_pos_of_lt h), Nat.mul_sub]
  omega

theorem firstWin_spec (cost imported retuned n : Nat) :
    pays cost imported retuned n ↔
      ∃ k, firstWin cost imported retuned = some k ∧ k ≤ n := by
  by_cases h : retuned < imported
  · simp [firstWin, h, win_iff h]
  · simp [firstWin, h, noSaving (Nat.le_of_not_lt h)]

theorem exercise5_stable :
    pairCounts (pairsOf [(10,10),(20,60),(30,50),(40,40),(50,30),(60,20)]) = (15,10) ∧
    firstWin 100 10 10 = none := by decide

theorem exercise6_swap :
    pairCounts (pairsOf [(10,20),(20,10),(30,30),(40,40),(50,50),(60,60)]) = (15,1) ∧
    firstWin 100 20 10 = some 11 := by decide

end Portability
