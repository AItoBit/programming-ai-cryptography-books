namespace ByteLifetime

def oldest (capacity total : Nat) : Nat := total - capacity
def retained (capacity total : Nat) : Nat := total - oldest capacity total
def payloadBytes (capacity width total : Nat) : Nat := width * retained capacity total
def slot (capacity step : Nat) : Nat := step % capacity
def value (step : Nat) : Nat := step % 251

def checksum (capacity width total : Nat) : Nat :=
  width * ((List.range (retained capacity total)).map
    (fun i => value (oldest capacity total + i))).sum

theorem retainedBound (capacity total : Nat) : retained capacity total ≤ capacity := by
  unfold retained oldest
  omega

theorem admissionDelta (capacity total : Nat) (beforeWrap : total < capacity) :
    retained capacity (total + 1) = retained capacity total + 1 := by
  unfold retained oldest
  omega

theorem retentionAfterWarmup (capacity total : Nat) (warm : capacity ≤ total) :
    retained capacity total = capacity := by
  unfold retained oldest
  omega

theorem logicalBytesAfterWarmup (capacity width total : Nat) (warm : capacity ≤ total) :
    payloadBytes capacity width total = width * capacity := by
  unfold payloadBytes
  rw [retentionAfterWarmup capacity total warm]

theorem liveWindow (capacity total index : Nat) (existsInTrace : index < total) :
    oldest capacity total ≤ index ↔ total - index ≤ capacity := by
  unfold oldest
  omega

theorem slotBound (capacity step : Nat) (nonempty : 0 < capacity) :
    slot capacity step < capacity := Nat.mod_lt step nonempty

theorem sameSlotNextCycle (capacity step : Nat) :
    slot capacity (step + capacity) = slot capacity step := by
  simp [slot, Nat.add_mod]

theorem exercisePartial :
    payloadBytes 7 3 2 = 6 ∧ checksum 7 3 2 = 3 := by decide

theorem exerciseWrap :
    payloadBytes 1 7 5 = 7 ∧ checksum 1 7 5 = 28 := by decide

set_option maxRecDepth 4096 in
theorem exerciseEqualFootprint :
    payloadBytes 128 32768 1792 = 4194304 ∧
    payloadBytes 256 16384 1792 = 4194304 := by decide

#print axioms retainedBound
#print axioms admissionDelta
#print axioms retentionAfterWarmup
#print axioms logicalBytesAfterWarmup
#print axioms liveWindow
#print axioms slotBound
#print axioms sameSlotNextCycle
#print axioms exercisePartial
#print axioms exerciseWrap
#print axioms exerciseEqualFootprint

end ByteLifetime
