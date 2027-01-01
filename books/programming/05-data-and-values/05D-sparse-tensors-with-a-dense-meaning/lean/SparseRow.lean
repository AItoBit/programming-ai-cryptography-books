import Lean.Elab.Tactic.Omega

namespace SparseRow
abbrev Nonzero := { x : Int // x ≠ 0 }
inductive Row where
  | tail (zeros : Nat)
  | next (gap : Nat) (value : Nonzero) (rest : Row)

def width : Row → Nat
  | .tail zeros => zeros
  | .next gap _ rest => gap+1+width rest

def dense : Row → List Int
  | .tail zeros => List.replicate zeros 0
  | .next gap value rest => List.replicate gap 0 ++ (value.val :: dense rest)

def prepend (count : Nat) : Row → Row
  | .tail zeros => .tail (count+zeros)
  | .next gap v rest => .next (count+gap) v rest

def encode : List Int → Row
  | [] => .tail 0
  | v::rest =>
    if h : v = 0 then prepend 1 (encode rest)
    else .next 0 ⟨v,h⟩ (encode rest)

theorem denseWidth (r : Row) : (dense r).length = width r := by
  induction r with
  | tail => simp [dense,width]
  | next gap value rest ih => simp [dense,width,ih,Nat.add_assoc,Nat.add_comm,Nat.add_left_comm]

theorem densePrepend (count : Nat) (r : Row) :
    dense (prepend count r) = List.replicate count 0 ++ dense r := by
  cases r with
  | tail => simp [prepend,dense]
  | next gap v rest =>
    simp only [prepend,dense]
    rw [← List.append_assoc,List.replicate_append_replicate]

theorem denseRoundTrip (row : List Int) : dense (encode row) = row := by
  induction row with
  | nil => rfl
  | cons v rest ih =>
    by_cases z : v = 0
    · subst v
      simp [encode,densePrepend,ih]
    · simp [encode,z,dense,ih]

theorem prependOne (count : Nat) (r : Row) :
    prepend 1 (prepend count r) = prepend (count+1) r := by
  cases r <;> simp [prepend,Nat.add_assoc,Nat.add_comm,Nat.add_left_comm]

theorem encodeLeadingZeros (count : Nat) (xs : List Int) :
    encode (List.replicate count 0 ++ xs) = prepend count (encode xs) := by
  induction count with
  | zero =>
    simp only [List.replicate_zero,List.nil_append]
    generalize encode xs = r
    cases r <;> simp [prepend]
  | succ count ih =>
    simp [List.replicate_succ,encode,ih,prependOne]

theorem sparseRoundTrip (r : Row) : encode (dense r) = r := by
  induction r with
  | tail n =>
    have h := encodeLeadingZeros n []
    simpa [dense,encode,prepend] using h
  | next gap v rest ih =>
    rw [dense,encodeLeadingZeros]
    simp [encode,v.property,ih,prepend]

def entries (base : Nat) : Row → List (Nat × Int)
  | .tail _ => []
  | .next gap value rest => (base+gap,value.val) :: entries (base+gap+1) rest

theorem entriesBounds (r : Row) (base : Nat) (e : Nat × Int)
    (member : e ∈ entries base r) : base ≤ e.1 ∧ e.1 < base+width r ∧ e.2 ≠ 0 := by
  induction r generalizing base with
  | tail => simp [entries] at member
  | next gap value rest ih =>
    simp only [entries,List.mem_cons] at member
    rcases member with eq | later
    · subst e
      exact ⟨by omega,by simp [width]; omega,value.property⟩
    · obtain ⟨first,last,v⟩ := ih (base+gap+1) later
      exact ⟨by omega,by simp [width]; omega,v⟩

theorem indicesStrict (r : Row) (base : Nat) :
    List.Pairwise (fun a b : Nat × Int => a.1 < b.1) (entries base r) := by
  induction r generalizing base with
  | tail => simp [entries]
  | next gap value rest ih =>
    simp only [entries,List.pairwise_cons]
    exact ⟨fun e he => by have lower := (entriesBounds rest (base+gap+1) e he).1; omega,
           ih (base+gap+1)⟩

def wordsNeeded (rows nnz : Nat) : Nat := (rows+1)+2*nnz

theorem storageComparison (rows columns nnz : Nat) :
    wordsNeeded rows nnz < rows*columns ↔ (rows+1)+2*nnz < rows*columns := Iff.rfl

theorem layoutExercise :
    entries 1 (encode [0,5,0,-3]) = [(2,5),(4,-3)] ∧
    entries 1 (encode [0,0,0,0]) = [] := by decide

theorem sweepExercise :
    wordsNeeded 16 205 = 427 ∧ wordsNeeded 16 512 = 1041 := by decide

def ofEntries (base limit : Nat) : List (Nat × Int) → Option Row
  | [] => if base ≤ limit then some (.tail (limit-base)) else none
  | (i,v)::tail =>
    if h : base ≤ i ∧ i < limit ∧ v ≠ 0 then
      (ofEntries (i+1) limit tail).map (fun rest => .next (i-base) ⟨v,h.2.2⟩ rest)
    else none

theorem entriesRoundTrip (r : Row) (base : Nat) :
    ofEntries base (base + width r) (entries base r) = some r := by
  induction r generalizing base with
  | tail n =>
    simp [width, entries, ofEntries, Nat.le_add_right] <;> omega
  | next gap v rest ih =>
    have h : base ≤ base+gap ∧ base+gap < base+width (.next gap v rest) ∧ v.val ≠ 0 :=
      ⟨by omega,by simp [width]; omega,v.property⟩
    have lim : base + width (.next gap v rest) = (base+gap+1)+width rest := by
      simp [width,Nat.add_assoc]
    have recursive :
        ofEntries (base+gap+1) (base + width (.next gap v rest))
          (entries (base+gap+1) rest) = some rest := by rw [lim]; exact ih _
    simp [entries,ofEntries,h,recursive] <;> omega

theorem acceptedEntries (xs : List (Nat × Int)) (base limit : Nat) (r : Row)
    (accepted : ofEntries base limit xs = some r) :
    entries base r = xs ∧ base+width r = limit := by
  induction xs generalizing base r with
  | nil =>
    by_cases h : base ≤ limit <;> simp [ofEntries,h] at accepted
    subst r
    simp [entries,width]
    omega
  | cons entry tail ih =>
    rcases entry with ⟨i,v⟩
    by_cases h : base ≤ i ∧ i < limit ∧ v ≠ 0
    · simp only [ofEntries,dif_pos h,Option.map_eq_some'] at accepted
      obtain ⟨rest,step,shape⟩ := accepted
      subst r
      have index : base+(i-base)=i := by omega
      obtain ⟨suffix,total⟩ := ih (i+1) rest step
      simp [entries,index,suffix,width]
      omega
    · simp [ofEntries,h] at accepted

def validEntries (base limit : Nat) : List (Nat × Int) → Prop
  | [] => base ≤ limit
  | (i,v)::tail => (base ≤ i ∧ i < limit ∧ v ≠ 0) ∧ validEntries (i+1) limit tail

theorem validAccepted (xs : List (Nat × Int)) (base limit : Nat)
    (h : validEntries base limit xs) : ∃ r, ofEntries base limit xs = some r := by
  induction xs generalizing base with
  | nil => exact ⟨.tail (limit-base),by simp [ofEntries,show base ≤ limit from h]⟩
  | cons p tail ih =>
    obtain ⟨i,v⟩ := p
    obtain ⟨guards,validTail⟩ := h
    obtain ⟨rest,success⟩ := ih (i+1) validTail
    exact ⟨.next (i-base) ⟨v,guards.2.2⟩ rest,by simp [ofEntries,guards,success]⟩

theorem invalidExercise :
    ofEntries 1 5 [(2,9),(2,6)] = none ∧
    ofEntries 1 5 [(2,9),(1,6)] = none ∧
    ofEntries 1 5 [(3,0)] = none := by
  exact ⟨rfl,rfl,rfl⟩

#print axioms validAccepted
#print axioms invalidExercise
#print axioms entriesRoundTrip
#print axioms acceptedEntries
#print axioms denseWidth
#print axioms densePrepend
#print axioms denseRoundTrip
#print axioms sparseRoundTrip
#print axioms entriesBounds
#print axioms indicesStrict
#print axioms storageComparison
#print axioms layoutExercise
#print axioms sweepExercise
end SparseRow
