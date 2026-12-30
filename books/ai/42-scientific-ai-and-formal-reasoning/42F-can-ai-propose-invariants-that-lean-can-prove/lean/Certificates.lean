import LoopProof
open Invariant42
set_option warningAsError true

def problem_train_00 : Problem where
  initial := fun n => ⟨0, (-4 : Int) * n + (-3), (0 : Int) * n + (-1)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-1), s.y + (-1)⟩
  goal := fun n s => s.x = (-5 : Int) * n + (-3)

def c_train_00_01 : Int → State → Prop := fun n s => s.x = (-4 : Int) * n + (-1 : Int) * s.i + (-3)

theorem c_train_00_01_init : Initialization problem_train_00 c_train_00_01 := by
  intro n hn
  simp [problem_train_00, c_train_00_01] <;> omega

theorem c_train_00_01_step : Preservation problem_train_00 c_train_00_01 := by
  intro n s hlo hhi h
  simp [problem_train_00, c_train_00_01] at * <;> omega

theorem c_train_00_01_exit : Exit problem_train_00 c_train_00_01 := by
  intro n s hnonneg hexit h
  simp [problem_train_00, c_train_00_01, delayed] at * <;> omega

theorem c_train_00_01_certificate : Certificate problem_train_00 c_train_00_01 :=
  ⟨c_train_00_01_init, c_train_00_01_step, c_train_00_01_exit⟩

theorem proof_c_train_00_01 (n : Nat) : problem_train_00.goal n (atHead problem_train_00.advance n (problem_train_00.initial n)) :=
  certifiedExit problem_train_00 c_train_00_01 c_train_00_01_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_train_00_01

example : atHead problem_train_00.advance 0 (problem_train_00.initial 0) = ⟨0, (-3), (-1)⟩ := by decide
example : atHead problem_train_00.advance 1 (problem_train_00.initial 1) = ⟨1, (-8), (-2)⟩ := by decide
example : atHead problem_train_00.advance 2 (problem_train_00.initial 2) = ⟨2, (-13), (-3)⟩ := by decide
example : atHead problem_train_00.advance 3 (problem_train_00.initial 3) = ⟨3, (-18), (-4)⟩ := by decide
example : atHead problem_train_00.advance 5 (problem_train_00.initial 5) = ⟨5, (-28), (-6)⟩ := by decide
example : atHead problem_train_00.advance 8 (problem_train_00.initial 8) = ⟨8, (-43), (-9)⟩ := by decide

def problem_train_01 : Problem where
  initial := fun n => ⟨0, (-5 : Int) * n + (5), (1 : Int) * n + (0)⟩
  advance := fun s => ⟨s.i + 1, s.x + (5), s.y + (5)⟩
  goal := fun n s => s.y = (6 : Int) * n + (0)

def c_train_01_04 : Int → State → Prop := fun n s => s.y = (1 : Int) * n + (5 : Int) * s.i + (0)

theorem c_train_01_04_init : Initialization problem_train_01 c_train_01_04 := by
  intro n hn
  simp [problem_train_01, c_train_01_04] <;> omega

theorem c_train_01_04_step : Preservation problem_train_01 c_train_01_04 := by
  intro n s hlo hhi h
  simp [problem_train_01, c_train_01_04] at * <;> omega

theorem c_train_01_04_exit : Exit problem_train_01 c_train_01_04 := by
  intro n s hnonneg hexit h
  simp [problem_train_01, c_train_01_04, delayed] at * <;> omega

theorem c_train_01_04_certificate : Certificate problem_train_01 c_train_01_04 :=
  ⟨c_train_01_04_init, c_train_01_04_step, c_train_01_04_exit⟩

theorem proof_c_train_01_04 (n : Nat) : problem_train_01.goal n (atHead problem_train_01.advance n (problem_train_01.initial n)) :=
  certifiedExit problem_train_01 c_train_01_04 c_train_01_04_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_train_01_04

example : atHead problem_train_01.advance 0 (problem_train_01.initial 0) = ⟨0, (5), (0)⟩ := by decide
example : atHead problem_train_01.advance 1 (problem_train_01.initial 1) = ⟨1, (5), (6)⟩ := by decide
example : atHead problem_train_01.advance 2 (problem_train_01.initial 2) = ⟨2, (5), (12)⟩ := by decide
example : atHead problem_train_01.advance 3 (problem_train_01.initial 3) = ⟨3, (5), (18)⟩ := by decide
example : atHead problem_train_01.advance 5 (problem_train_01.initial 5) = ⟨5, (5), (30)⟩ := by decide
example : atHead problem_train_01.advance 8 (problem_train_01.initial 8) = ⟨8, (5), (48)⟩ := by decide

def problem_train_02 : Problem where
  initial := fun n => ⟨0, (-1 : Int) * n + (-1), (2 : Int) * n + (5)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-1), s.y + (-5)⟩
  goal := fun n s => s.x = (-2 : Int) * n + (-1)

def c_train_02_01 : Int → State → Prop := fun n s => s.x = (-1 : Int) * n + (-1 : Int) * s.i + (-1)

theorem c_train_02_01_init : Initialization problem_train_02 c_train_02_01 := by
  intro n hn
  simp [problem_train_02, c_train_02_01] <;> omega

theorem c_train_02_01_step : Preservation problem_train_02 c_train_02_01 := by
  intro n s hlo hhi h
  simp [problem_train_02, c_train_02_01] at * <;> omega

theorem c_train_02_01_exit : Exit problem_train_02 c_train_02_01 := by
  intro n s hnonneg hexit h
  simp [problem_train_02, c_train_02_01, delayed] at * <;> omega

theorem c_train_02_01_certificate : Certificate problem_train_02 c_train_02_01 :=
  ⟨c_train_02_01_init, c_train_02_01_step, c_train_02_01_exit⟩

theorem proof_c_train_02_01 (n : Nat) : problem_train_02.goal n (atHead problem_train_02.advance n (problem_train_02.initial n)) :=
  certifiedExit problem_train_02 c_train_02_01 c_train_02_01_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_train_02_01

example : atHead problem_train_02.advance 0 (problem_train_02.initial 0) = ⟨0, (-1), (5)⟩ := by decide
example : atHead problem_train_02.advance 1 (problem_train_02.initial 1) = ⟨1, (-3), (2)⟩ := by decide
example : atHead problem_train_02.advance 2 (problem_train_02.initial 2) = ⟨2, (-5), (-1)⟩ := by decide
example : atHead problem_train_02.advance 3 (problem_train_02.initial 3) = ⟨3, (-7), (-4)⟩ := by decide
example : atHead problem_train_02.advance 5 (problem_train_02.initial 5) = ⟨5, (-11), (-10)⟩ := by decide
example : atHead problem_train_02.advance 8 (problem_train_02.initial 8) = ⟨8, (-17), (-19)⟩ := by decide

def problem_train_03 : Problem where
  initial := fun n => ⟨0, (2 : Int) * n + (-4), (5 : Int) * n + (-4)⟩
  advance := fun s => ⟨s.i + 1, s.x + (1), s.y + (-4)⟩
  goal := fun n s => s.y = (1 : Int) * n + (-4)

def c_train_03_04 : Int → State → Prop := fun n s => s.y = (5 : Int) * n + (-4 : Int) * s.i + (-4)

theorem c_train_03_04_init : Initialization problem_train_03 c_train_03_04 := by
  intro n hn
  simp [problem_train_03, c_train_03_04] <;> omega

theorem c_train_03_04_step : Preservation problem_train_03 c_train_03_04 := by
  intro n s hlo hhi h
  simp [problem_train_03, c_train_03_04] at * <;> omega

theorem c_train_03_04_exit : Exit problem_train_03 c_train_03_04 := by
  intro n s hnonneg hexit h
  simp [problem_train_03, c_train_03_04, delayed] at * <;> omega

theorem c_train_03_04_certificate : Certificate problem_train_03 c_train_03_04 :=
  ⟨c_train_03_04_init, c_train_03_04_step, c_train_03_04_exit⟩

theorem proof_c_train_03_04 (n : Nat) : problem_train_03.goal n (atHead problem_train_03.advance n (problem_train_03.initial n)) :=
  certifiedExit problem_train_03 c_train_03_04 c_train_03_04_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_train_03_04

example : atHead problem_train_03.advance 0 (problem_train_03.initial 0) = ⟨0, (-4), (-4)⟩ := by decide
example : atHead problem_train_03.advance 1 (problem_train_03.initial 1) = ⟨1, (-1), (-3)⟩ := by decide
example : atHead problem_train_03.advance 2 (problem_train_03.initial 2) = ⟨2, (2), (-2)⟩ := by decide
example : atHead problem_train_03.advance 3 (problem_train_03.initial 3) = ⟨3, (5), (-1)⟩ := by decide
example : atHead problem_train_03.advance 5 (problem_train_03.initial 5) = ⟨5, (11), (1)⟩ := by decide
example : atHead problem_train_03.advance 8 (problem_train_03.initial 8) = ⟨8, (20), (4)⟩ := by decide

def problem_train_04 : Problem where
  initial := fun n => ⟨0, (3 : Int) * n + (-2), (0 : Int) * n + (1)⟩
  advance := fun s => ⟨s.i + 1, s.x + (3), s.y + (3)⟩
  goal := fun n s => s.x = (6 : Int) * n + (-2)

def c_train_04_01 : Int → State → Prop := fun n s => s.x = (3 : Int) * n + (3 : Int) * s.i + (-2)

theorem c_train_04_01_init : Initialization problem_train_04 c_train_04_01 := by
  intro n hn
  simp [problem_train_04, c_train_04_01] <;> omega

theorem c_train_04_01_step : Preservation problem_train_04 c_train_04_01 := by
  intro n s hlo hhi h
  simp [problem_train_04, c_train_04_01] at * <;> omega

theorem c_train_04_01_exit : Exit problem_train_04 c_train_04_01 := by
  intro n s hnonneg hexit h
  simp [problem_train_04, c_train_04_01, delayed] at * <;> omega

theorem c_train_04_01_certificate : Certificate problem_train_04 c_train_04_01 :=
  ⟨c_train_04_01_init, c_train_04_01_step, c_train_04_01_exit⟩

theorem proof_c_train_04_01 (n : Nat) : problem_train_04.goal n (atHead problem_train_04.advance n (problem_train_04.initial n)) :=
  certifiedExit problem_train_04 c_train_04_01 c_train_04_01_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_train_04_01

example : atHead problem_train_04.advance 0 (problem_train_04.initial 0) = ⟨0, (-2), (1)⟩ := by decide
example : atHead problem_train_04.advance 1 (problem_train_04.initial 1) = ⟨1, (4), (4)⟩ := by decide
example : atHead problem_train_04.advance 2 (problem_train_04.initial 2) = ⟨2, (10), (7)⟩ := by decide
example : atHead problem_train_04.advance 3 (problem_train_04.initial 3) = ⟨3, (16), (10)⟩ := by decide
example : atHead problem_train_04.advance 5 (problem_train_04.initial 5) = ⟨5, (28), (16)⟩ := by decide
example : atHead problem_train_04.advance 8 (problem_train_04.initial 8) = ⟨8, (46), (25)⟩ := by decide

def problem_train_05 : Problem where
  initial := fun n => ⟨0, (3 : Int) * n + (-4), (-5 : Int) * n + (-3)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-1), s.y + (-2)⟩
  goal := fun n s => s.y = (-7 : Int) * n + (-3)

def c_train_05_04 : Int → State → Prop := fun n s => s.y = (-5 : Int) * n + (-2 : Int) * s.i + (-3)

theorem c_train_05_04_init : Initialization problem_train_05 c_train_05_04 := by
  intro n hn
  simp [problem_train_05, c_train_05_04] <;> omega

theorem c_train_05_04_step : Preservation problem_train_05 c_train_05_04 := by
  intro n s hlo hhi h
  simp [problem_train_05, c_train_05_04] at * <;> omega

theorem c_train_05_04_exit : Exit problem_train_05 c_train_05_04 := by
  intro n s hnonneg hexit h
  simp [problem_train_05, c_train_05_04, delayed] at * <;> omega

theorem c_train_05_04_certificate : Certificate problem_train_05 c_train_05_04 :=
  ⟨c_train_05_04_init, c_train_05_04_step, c_train_05_04_exit⟩

theorem proof_c_train_05_04 (n : Nat) : problem_train_05.goal n (atHead problem_train_05.advance n (problem_train_05.initial n)) :=
  certifiedExit problem_train_05 c_train_05_04 c_train_05_04_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_train_05_04

example : atHead problem_train_05.advance 0 (problem_train_05.initial 0) = ⟨0, (-4), (-3)⟩ := by decide
example : atHead problem_train_05.advance 1 (problem_train_05.initial 1) = ⟨1, (-2), (-10)⟩ := by decide
example : atHead problem_train_05.advance 2 (problem_train_05.initial 2) = ⟨2, (0), (-17)⟩ := by decide
example : atHead problem_train_05.advance 3 (problem_train_05.initial 3) = ⟨3, (2), (-24)⟩ := by decide
example : atHead problem_train_05.advance 5 (problem_train_05.initial 5) = ⟨5, (6), (-38)⟩ := by decide
example : atHead problem_train_05.advance 8 (problem_train_05.initial 8) = ⟨8, (12), (-59)⟩ := by decide

def problem_train_06 : Problem where
  initial := fun n => ⟨0, (-4 : Int) * n + (-3), (0 : Int) * n + (1)⟩
  advance := fun s => ⟨s.i + 1, s.x + (3), s.y + (-3)⟩
  goal := fun n s => s.x = (-1 : Int) * n + (-3)

def c_train_06_01 : Int → State → Prop := fun n s => s.x = (-4 : Int) * n + (3 : Int) * s.i + (-3)

theorem c_train_06_01_init : Initialization problem_train_06 c_train_06_01 := by
  intro n hn
  simp [problem_train_06, c_train_06_01] <;> omega

theorem c_train_06_01_step : Preservation problem_train_06 c_train_06_01 := by
  intro n s hlo hhi h
  simp [problem_train_06, c_train_06_01] at * <;> omega

theorem c_train_06_01_exit : Exit problem_train_06 c_train_06_01 := by
  intro n s hnonneg hexit h
  simp [problem_train_06, c_train_06_01, delayed] at * <;> omega

theorem c_train_06_01_certificate : Certificate problem_train_06 c_train_06_01 :=
  ⟨c_train_06_01_init, c_train_06_01_step, c_train_06_01_exit⟩

theorem proof_c_train_06_01 (n : Nat) : problem_train_06.goal n (atHead problem_train_06.advance n (problem_train_06.initial n)) :=
  certifiedExit problem_train_06 c_train_06_01 c_train_06_01_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_train_06_01

example : atHead problem_train_06.advance 0 (problem_train_06.initial 0) = ⟨0, (-3), (1)⟩ := by decide
example : atHead problem_train_06.advance 1 (problem_train_06.initial 1) = ⟨1, (-4), (-2)⟩ := by decide
example : atHead problem_train_06.advance 2 (problem_train_06.initial 2) = ⟨2, (-5), (-5)⟩ := by decide
example : atHead problem_train_06.advance 3 (problem_train_06.initial 3) = ⟨3, (-6), (-8)⟩ := by decide
example : atHead problem_train_06.advance 5 (problem_train_06.initial 5) = ⟨5, (-8), (-14)⟩ := by decide
example : atHead problem_train_06.advance 8 (problem_train_06.initial 8) = ⟨8, (-11), (-23)⟩ := by decide

def problem_train_07 : Problem where
  initial := fun n => ⟨0, (4 : Int) * n + (-1), (5 : Int) * n + (3)⟩
  advance := fun s => ⟨s.i + 1, s.x + (4), s.y + (-4)⟩
  goal := fun n s => s.y = (1 : Int) * n + (3)

def c_train_07_04 : Int → State → Prop := fun n s => s.y = (5 : Int) * n + (-4 : Int) * s.i + (3)

theorem c_train_07_04_init : Initialization problem_train_07 c_train_07_04 := by
  intro n hn
  simp [problem_train_07, c_train_07_04] <;> omega

theorem c_train_07_04_step : Preservation problem_train_07 c_train_07_04 := by
  intro n s hlo hhi h
  simp [problem_train_07, c_train_07_04] at * <;> omega

theorem c_train_07_04_exit : Exit problem_train_07 c_train_07_04 := by
  intro n s hnonneg hexit h
  simp [problem_train_07, c_train_07_04, delayed] at * <;> omega

theorem c_train_07_04_certificate : Certificate problem_train_07 c_train_07_04 :=
  ⟨c_train_07_04_init, c_train_07_04_step, c_train_07_04_exit⟩

theorem proof_c_train_07_04 (n : Nat) : problem_train_07.goal n (atHead problem_train_07.advance n (problem_train_07.initial n)) :=
  certifiedExit problem_train_07 c_train_07_04 c_train_07_04_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_train_07_04

example : atHead problem_train_07.advance 0 (problem_train_07.initial 0) = ⟨0, (-1), (3)⟩ := by decide
example : atHead problem_train_07.advance 1 (problem_train_07.initial 1) = ⟨1, (7), (4)⟩ := by decide
example : atHead problem_train_07.advance 2 (problem_train_07.initial 2) = ⟨2, (15), (5)⟩ := by decide
example : atHead problem_train_07.advance 3 (problem_train_07.initial 3) = ⟨3, (23), (6)⟩ := by decide
example : atHead problem_train_07.advance 5 (problem_train_07.initial 5) = ⟨5, (39), (8)⟩ := by decide
example : atHead problem_train_07.advance 8 (problem_train_07.initial 8) = ⟨8, (63), (11)⟩ := by decide

def problem_affine_00 : Problem where
  initial := fun n => ⟨0, (4 : Int) * n + (5), (2 : Int) * n + (-3)⟩
  advance := fun s => ⟨s.i + 1, s.x + (2), s.y + (5)⟩
  goal := fun n s => s.x = (6 : Int) * n + (5)

def c_affine_00_01 : Int → State → Prop := fun n s => s.x = (4 : Int) * n + (2 : Int) * s.i + (5)

theorem c_affine_00_01_init : Initialization problem_affine_00 c_affine_00_01 := by
  intro n hn
  simp [problem_affine_00, c_affine_00_01] <;> omega

theorem c_affine_00_01_step : Preservation problem_affine_00 c_affine_00_01 := by
  intro n s hlo hhi h
  simp [problem_affine_00, c_affine_00_01] at * <;> omega

theorem c_affine_00_01_exit : Exit problem_affine_00 c_affine_00_01 := by
  intro n s hnonneg hexit h
  simp [problem_affine_00, c_affine_00_01, delayed] at * <;> omega

theorem c_affine_00_01_certificate : Certificate problem_affine_00 c_affine_00_01 :=
  ⟨c_affine_00_01_init, c_affine_00_01_step, c_affine_00_01_exit⟩

theorem proof_c_affine_00_01 (n : Nat) : problem_affine_00.goal n (atHead problem_affine_00.advance n (problem_affine_00.initial n)) :=
  certifiedExit problem_affine_00 c_affine_00_01 c_affine_00_01_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_affine_00_01

example : atHead problem_affine_00.advance 0 (problem_affine_00.initial 0) = ⟨0, (5), (-3)⟩ := by decide
example : atHead problem_affine_00.advance 1 (problem_affine_00.initial 1) = ⟨1, (11), (4)⟩ := by decide
example : atHead problem_affine_00.advance 2 (problem_affine_00.initial 2) = ⟨2, (17), (11)⟩ := by decide
example : atHead problem_affine_00.advance 3 (problem_affine_00.initial 3) = ⟨3, (23), (18)⟩ := by decide
example : atHead problem_affine_00.advance 5 (problem_affine_00.initial 5) = ⟨5, (35), (32)⟩ := by decide
example : atHead problem_affine_00.advance 8 (problem_affine_00.initial 8) = ⟨8, (53), (53)⟩ := by decide

def problem_affine_01 : Problem where
  initial := fun n => ⟨0, (1 : Int) * n + (-2), (1 : Int) * n + (1)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-2), s.y + (-3)⟩
  goal := fun n s => s.y = (-2 : Int) * n + (1)

def c_affine_01_04 : Int → State → Prop := fun n s => s.y = (1 : Int) * n + (-3 : Int) * s.i + (1)

theorem c_affine_01_04_init : Initialization problem_affine_01 c_affine_01_04 := by
  intro n hn
  simp [problem_affine_01, c_affine_01_04] <;> omega

theorem c_affine_01_04_step : Preservation problem_affine_01 c_affine_01_04 := by
  intro n s hlo hhi h
  simp [problem_affine_01, c_affine_01_04] at * <;> omega

theorem c_affine_01_04_exit : Exit problem_affine_01 c_affine_01_04 := by
  intro n s hnonneg hexit h
  simp [problem_affine_01, c_affine_01_04, delayed] at * <;> omega

theorem c_affine_01_04_certificate : Certificate problem_affine_01 c_affine_01_04 :=
  ⟨c_affine_01_04_init, c_affine_01_04_step, c_affine_01_04_exit⟩

theorem proof_c_affine_01_04 (n : Nat) : problem_affine_01.goal n (atHead problem_affine_01.advance n (problem_affine_01.initial n)) :=
  certifiedExit problem_affine_01 c_affine_01_04 c_affine_01_04_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_affine_01_04

example : atHead problem_affine_01.advance 0 (problem_affine_01.initial 0) = ⟨0, (-2), (1)⟩ := by decide
example : atHead problem_affine_01.advance 1 (problem_affine_01.initial 1) = ⟨1, (-3), (-1)⟩ := by decide
example : atHead problem_affine_01.advance 2 (problem_affine_01.initial 2) = ⟨2, (-4), (-3)⟩ := by decide
example : atHead problem_affine_01.advance 3 (problem_affine_01.initial 3) = ⟨3, (-5), (-5)⟩ := by decide
example : atHead problem_affine_01.advance 5 (problem_affine_01.initial 5) = ⟨5, (-7), (-9)⟩ := by decide
example : atHead problem_affine_01.advance 8 (problem_affine_01.initial 8) = ⟨8, (-10), (-15)⟩ := by decide

def problem_affine_02 : Problem where
  initial := fun n => ⟨0, (1 : Int) * n + (5), (5 : Int) * n + (-3)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-5), s.y + (2)⟩
  goal := fun n s => s.x = (-4 : Int) * n + (5)

def c_affine_02_01 : Int → State → Prop := fun n s => s.x = (1 : Int) * n + (-5 : Int) * s.i + (5)

theorem c_affine_02_01_init : Initialization problem_affine_02 c_affine_02_01 := by
  intro n hn
  simp [problem_affine_02, c_affine_02_01] <;> omega

theorem c_affine_02_01_step : Preservation problem_affine_02 c_affine_02_01 := by
  intro n s hlo hhi h
  simp [problem_affine_02, c_affine_02_01] at * <;> omega

theorem c_affine_02_01_exit : Exit problem_affine_02 c_affine_02_01 := by
  intro n s hnonneg hexit h
  simp [problem_affine_02, c_affine_02_01, delayed] at * <;> omega

theorem c_affine_02_01_certificate : Certificate problem_affine_02 c_affine_02_01 :=
  ⟨c_affine_02_01_init, c_affine_02_01_step, c_affine_02_01_exit⟩

theorem proof_c_affine_02_01 (n : Nat) : problem_affine_02.goal n (atHead problem_affine_02.advance n (problem_affine_02.initial n)) :=
  certifiedExit problem_affine_02 c_affine_02_01 c_affine_02_01_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_affine_02_01

example : atHead problem_affine_02.advance 0 (problem_affine_02.initial 0) = ⟨0, (5), (-3)⟩ := by decide
example : atHead problem_affine_02.advance 1 (problem_affine_02.initial 1) = ⟨1, (1), (4)⟩ := by decide
example : atHead problem_affine_02.advance 2 (problem_affine_02.initial 2) = ⟨2, (-3), (11)⟩ := by decide
example : atHead problem_affine_02.advance 3 (problem_affine_02.initial 3) = ⟨3, (-7), (18)⟩ := by decide
example : atHead problem_affine_02.advance 5 (problem_affine_02.initial 5) = ⟨5, (-15), (32)⟩ := by decide
example : atHead problem_affine_02.advance 8 (problem_affine_02.initial 8) = ⟨8, (-27), (53)⟩ := by decide

def problem_affine_03 : Problem where
  initial := fun n => ⟨0, (-5 : Int) * n + (4), (4 : Int) * n + (4)⟩
  advance := fun s => ⟨s.i + 1, s.x + (3), s.y + (1)⟩
  goal := fun n s => s.y = (5 : Int) * n + (4)

def c_affine_03_04 : Int → State → Prop := fun n s => s.y = (4 : Int) * n + (1 : Int) * s.i + (4)

theorem c_affine_03_04_init : Initialization problem_affine_03 c_affine_03_04 := by
  intro n hn
  simp [problem_affine_03, c_affine_03_04] <;> omega

theorem c_affine_03_04_step : Preservation problem_affine_03 c_affine_03_04 := by
  intro n s hlo hhi h
  simp [problem_affine_03, c_affine_03_04] at * <;> omega

theorem c_affine_03_04_exit : Exit problem_affine_03 c_affine_03_04 := by
  intro n s hnonneg hexit h
  simp [problem_affine_03, c_affine_03_04, delayed] at * <;> omega

theorem c_affine_03_04_certificate : Certificate problem_affine_03 c_affine_03_04 :=
  ⟨c_affine_03_04_init, c_affine_03_04_step, c_affine_03_04_exit⟩

theorem proof_c_affine_03_04 (n : Nat) : problem_affine_03.goal n (atHead problem_affine_03.advance n (problem_affine_03.initial n)) :=
  certifiedExit problem_affine_03 c_affine_03_04 c_affine_03_04_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_affine_03_04

example : atHead problem_affine_03.advance 0 (problem_affine_03.initial 0) = ⟨0, (4), (4)⟩ := by decide
example : atHead problem_affine_03.advance 1 (problem_affine_03.initial 1) = ⟨1, (2), (9)⟩ := by decide
example : atHead problem_affine_03.advance 2 (problem_affine_03.initial 2) = ⟨2, (0), (14)⟩ := by decide
example : atHead problem_affine_03.advance 3 (problem_affine_03.initial 3) = ⟨3, (-2), (19)⟩ := by decide
example : atHead problem_affine_03.advance 5 (problem_affine_03.initial 5) = ⟨5, (-6), (29)⟩ := by decide
example : atHead problem_affine_03.advance 8 (problem_affine_03.initial 8) = ⟨8, (-12), (44)⟩ := by decide

def problem_affine_04 : Problem where
  initial := fun n => ⟨0, (0 : Int) * n + (-5), (1 : Int) * n + (-1)⟩
  advance := fun s => ⟨s.i + 1, s.x + (3), s.y + (-3)⟩
  goal := fun n s => s.x = (3 : Int) * n + (-5)

def c_affine_04_01 : Int → State → Prop := fun n s => s.x = (0 : Int) * n + (3 : Int) * s.i + (-5)

theorem c_affine_04_01_init : Initialization problem_affine_04 c_affine_04_01 := by
  intro n hn
  simp [problem_affine_04, c_affine_04_01] <;> omega

theorem c_affine_04_01_step : Preservation problem_affine_04 c_affine_04_01 := by
  intro n s hlo hhi h
  simp [problem_affine_04, c_affine_04_01] at * <;> omega

theorem c_affine_04_01_exit : Exit problem_affine_04 c_affine_04_01 := by
  intro n s hnonneg hexit h
  simp [problem_affine_04, c_affine_04_01, delayed] at * <;> omega

theorem c_affine_04_01_certificate : Certificate problem_affine_04 c_affine_04_01 :=
  ⟨c_affine_04_01_init, c_affine_04_01_step, c_affine_04_01_exit⟩

theorem proof_c_affine_04_01 (n : Nat) : problem_affine_04.goal n (atHead problem_affine_04.advance n (problem_affine_04.initial n)) :=
  certifiedExit problem_affine_04 c_affine_04_01 c_affine_04_01_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_affine_04_01

example : atHead problem_affine_04.advance 0 (problem_affine_04.initial 0) = ⟨0, (-5), (-1)⟩ := by decide
example : atHead problem_affine_04.advance 1 (problem_affine_04.initial 1) = ⟨1, (-2), (-3)⟩ := by decide
example : atHead problem_affine_04.advance 2 (problem_affine_04.initial 2) = ⟨2, (1), (-5)⟩ := by decide
example : atHead problem_affine_04.advance 3 (problem_affine_04.initial 3) = ⟨3, (4), (-7)⟩ := by decide
example : atHead problem_affine_04.advance 5 (problem_affine_04.initial 5) = ⟨5, (10), (-11)⟩ := by decide
example : atHead problem_affine_04.advance 8 (problem_affine_04.initial 8) = ⟨8, (19), (-17)⟩ := by decide

def problem_affine_05 : Problem where
  initial := fun n => ⟨0, (1 : Int) * n + (-2), (3 : Int) * n + (1)⟩
  advance := fun s => ⟨s.i + 1, s.x + (3), s.y + (4)⟩
  goal := fun n s => s.y = (7 : Int) * n + (1)

def c_affine_05_04 : Int → State → Prop := fun n s => s.y = (3 : Int) * n + (4 : Int) * s.i + (1)

theorem c_affine_05_04_init : Initialization problem_affine_05 c_affine_05_04 := by
  intro n hn
  simp [problem_affine_05, c_affine_05_04] <;> omega

theorem c_affine_05_04_step : Preservation problem_affine_05 c_affine_05_04 := by
  intro n s hlo hhi h
  simp [problem_affine_05, c_affine_05_04] at * <;> omega

theorem c_affine_05_04_exit : Exit problem_affine_05 c_affine_05_04 := by
  intro n s hnonneg hexit h
  simp [problem_affine_05, c_affine_05_04, delayed] at * <;> omega

theorem c_affine_05_04_certificate : Certificate problem_affine_05 c_affine_05_04 :=
  ⟨c_affine_05_04_init, c_affine_05_04_step, c_affine_05_04_exit⟩

theorem proof_c_affine_05_04 (n : Nat) : problem_affine_05.goal n (atHead problem_affine_05.advance n (problem_affine_05.initial n)) :=
  certifiedExit problem_affine_05 c_affine_05_04 c_affine_05_04_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_affine_05_04

example : atHead problem_affine_05.advance 0 (problem_affine_05.initial 0) = ⟨0, (-2), (1)⟩ := by decide
example : atHead problem_affine_05.advance 1 (problem_affine_05.initial 1) = ⟨1, (2), (8)⟩ := by decide
example : atHead problem_affine_05.advance 2 (problem_affine_05.initial 2) = ⟨2, (6), (15)⟩ := by decide
example : atHead problem_affine_05.advance 3 (problem_affine_05.initial 3) = ⟨3, (10), (22)⟩ := by decide
example : atHead problem_affine_05.advance 5 (problem_affine_05.initial 5) = ⟨5, (18), (36)⟩ := by decide
example : atHead problem_affine_05.advance 8 (problem_affine_05.initial 8) = ⟨8, (30), (57)⟩ := by decide

def problem_combined_00 : Problem where
  initial := fun n => ⟨0, (3 : Int) * n + (5), (5 : Int) * n + (0)⟩
  advance := fun s => ⟨s.i + 1, s.x + (5), s.y + (5)⟩
  goal := fun n s => (s.x + s.y) = (18 : Int) * n + (5)

def c_combined_00_07 : Int → State → Prop := fun n s => (s.x + s.y) = (8 : Int) * n + (10 : Int) * s.i + (5)

theorem c_combined_00_07_init : Initialization problem_combined_00 c_combined_00_07 := by
  intro n hn
  simp [problem_combined_00, c_combined_00_07] <;> omega

theorem c_combined_00_07_step : Preservation problem_combined_00 c_combined_00_07 := by
  intro n s hlo hhi h
  simp [problem_combined_00, c_combined_00_07] at * <;> omega

theorem c_combined_00_07_exit : Exit problem_combined_00 c_combined_00_07 := by
  intro n s hnonneg hexit h
  simp [problem_combined_00, c_combined_00_07, delayed] at * <;> omega

theorem c_combined_00_07_certificate : Certificate problem_combined_00 c_combined_00_07 :=
  ⟨c_combined_00_07_init, c_combined_00_07_step, c_combined_00_07_exit⟩

theorem proof_c_combined_00_07 (n : Nat) : problem_combined_00.goal n (atHead problem_combined_00.advance n (problem_combined_00.initial n)) :=
  certifiedExit problem_combined_00 c_combined_00_07 c_combined_00_07_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_combined_00_07

example : atHead problem_combined_00.advance 0 (problem_combined_00.initial 0) = ⟨0, (5), (0)⟩ := by decide
example : atHead problem_combined_00.advance 1 (problem_combined_00.initial 1) = ⟨1, (13), (10)⟩ := by decide
example : atHead problem_combined_00.advance 2 (problem_combined_00.initial 2) = ⟨2, (21), (20)⟩ := by decide
example : atHead problem_combined_00.advance 3 (problem_combined_00.initial 3) = ⟨3, (29), (30)⟩ := by decide
example : atHead problem_combined_00.advance 5 (problem_combined_00.initial 5) = ⟨5, (45), (50)⟩ := by decide
example : atHead problem_combined_00.advance 8 (problem_combined_00.initial 8) = ⟨8, (69), (80)⟩ := by decide

def problem_combined_01 : Problem where
  initial := fun n => ⟨0, (-1 : Int) * n + (-2), (5 : Int) * n + (-4)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-2), s.y + (3)⟩
  goal := fun n s => (s.x - s.y) = (-11 : Int) * n + (2)

def c_combined_01_10 : Int → State → Prop := fun n s => (s.x - s.y) = (-6 : Int) * n + (-5 : Int) * s.i + (2)

theorem c_combined_01_10_init : Initialization problem_combined_01 c_combined_01_10 := by
  intro n hn
  simp [problem_combined_01, c_combined_01_10] <;> omega

theorem c_combined_01_10_step : Preservation problem_combined_01 c_combined_01_10 := by
  intro n s hlo hhi h
  simp [problem_combined_01, c_combined_01_10] at * <;> omega

theorem c_combined_01_10_exit : Exit problem_combined_01 c_combined_01_10 := by
  intro n s hnonneg hexit h
  simp [problem_combined_01, c_combined_01_10, delayed] at * <;> omega

theorem c_combined_01_10_certificate : Certificate problem_combined_01 c_combined_01_10 :=
  ⟨c_combined_01_10_init, c_combined_01_10_step, c_combined_01_10_exit⟩

theorem proof_c_combined_01_10 (n : Nat) : problem_combined_01.goal n (atHead problem_combined_01.advance n (problem_combined_01.initial n)) :=
  certifiedExit problem_combined_01 c_combined_01_10 c_combined_01_10_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_combined_01_10

example : atHead problem_combined_01.advance 0 (problem_combined_01.initial 0) = ⟨0, (-2), (-4)⟩ := by decide
example : atHead problem_combined_01.advance 1 (problem_combined_01.initial 1) = ⟨1, (-5), (4)⟩ := by decide
example : atHead problem_combined_01.advance 2 (problem_combined_01.initial 2) = ⟨2, (-8), (12)⟩ := by decide
example : atHead problem_combined_01.advance 3 (problem_combined_01.initial 3) = ⟨3, (-11), (20)⟩ := by decide
example : atHead problem_combined_01.advance 5 (problem_combined_01.initial 5) = ⟨5, (-17), (36)⟩ := by decide
example : atHead problem_combined_01.advance 8 (problem_combined_01.initial 8) = ⟨8, (-26), (60)⟩ := by decide

def problem_combined_02 : Problem where
  initial := fun n => ⟨0, (2 : Int) * n + (1), (0 : Int) * n + (0)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-5), s.y + (-4)⟩
  goal := fun n s => (s.x + s.y) = (-7 : Int) * n + (1)

def c_combined_02_07 : Int → State → Prop := fun n s => (s.x + s.y) = (2 : Int) * n + (-9 : Int) * s.i + (1)

theorem c_combined_02_07_init : Initialization problem_combined_02 c_combined_02_07 := by
  intro n hn
  simp [problem_combined_02, c_combined_02_07] <;> omega

theorem c_combined_02_07_step : Preservation problem_combined_02 c_combined_02_07 := by
  intro n s hlo hhi h
  simp [problem_combined_02, c_combined_02_07] at * <;> omega

theorem c_combined_02_07_exit : Exit problem_combined_02 c_combined_02_07 := by
  intro n s hnonneg hexit h
  simp [problem_combined_02, c_combined_02_07, delayed] at * <;> omega

theorem c_combined_02_07_certificate : Certificate problem_combined_02 c_combined_02_07 :=
  ⟨c_combined_02_07_init, c_combined_02_07_step, c_combined_02_07_exit⟩

theorem proof_c_combined_02_07 (n : Nat) : problem_combined_02.goal n (atHead problem_combined_02.advance n (problem_combined_02.initial n)) :=
  certifiedExit problem_combined_02 c_combined_02_07 c_combined_02_07_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_combined_02_07

example : atHead problem_combined_02.advance 0 (problem_combined_02.initial 0) = ⟨0, (1), (0)⟩ := by decide
example : atHead problem_combined_02.advance 1 (problem_combined_02.initial 1) = ⟨1, (-2), (-4)⟩ := by decide
example : atHead problem_combined_02.advance 2 (problem_combined_02.initial 2) = ⟨2, (-5), (-8)⟩ := by decide
example : atHead problem_combined_02.advance 3 (problem_combined_02.initial 3) = ⟨3, (-8), (-12)⟩ := by decide
example : atHead problem_combined_02.advance 5 (problem_combined_02.initial 5) = ⟨5, (-14), (-20)⟩ := by decide
example : atHead problem_combined_02.advance 8 (problem_combined_02.initial 8) = ⟨8, (-23), (-32)⟩ := by decide

def problem_combined_03 : Problem where
  initial := fun n => ⟨0, (-4 : Int) * n + (2), (2 : Int) * n + (-1)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-5), s.y + (3)⟩
  goal := fun n s => (s.x - s.y) = (-14 : Int) * n + (3)

def c_combined_03_10 : Int → State → Prop := fun n s => (s.x - s.y) = (-6 : Int) * n + (-8 : Int) * s.i + (3)

theorem c_combined_03_10_init : Initialization problem_combined_03 c_combined_03_10 := by
  intro n hn
  simp [problem_combined_03, c_combined_03_10] <;> omega

theorem c_combined_03_10_step : Preservation problem_combined_03 c_combined_03_10 := by
  intro n s hlo hhi h
  simp [problem_combined_03, c_combined_03_10] at * <;> omega

theorem c_combined_03_10_exit : Exit problem_combined_03 c_combined_03_10 := by
  intro n s hnonneg hexit h
  simp [problem_combined_03, c_combined_03_10, delayed] at * <;> omega

theorem c_combined_03_10_certificate : Certificate problem_combined_03 c_combined_03_10 :=
  ⟨c_combined_03_10_init, c_combined_03_10_step, c_combined_03_10_exit⟩

theorem proof_c_combined_03_10 (n : Nat) : problem_combined_03.goal n (atHead problem_combined_03.advance n (problem_combined_03.initial n)) :=
  certifiedExit problem_combined_03 c_combined_03_10 c_combined_03_10_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_combined_03_10

example : atHead problem_combined_03.advance 0 (problem_combined_03.initial 0) = ⟨0, (2), (-1)⟩ := by decide
example : atHead problem_combined_03.advance 1 (problem_combined_03.initial 1) = ⟨1, (-7), (4)⟩ := by decide
example : atHead problem_combined_03.advance 2 (problem_combined_03.initial 2) = ⟨2, (-16), (9)⟩ := by decide
example : atHead problem_combined_03.advance 3 (problem_combined_03.initial 3) = ⟨3, (-25), (14)⟩ := by decide
example : atHead problem_combined_03.advance 5 (problem_combined_03.initial 5) = ⟨5, (-43), (24)⟩ := by decide
example : atHead problem_combined_03.advance 8 (problem_combined_03.initial 8) = ⟨8, (-70), (39)⟩ := by decide

def problem_combined_04 : Problem where
  initial := fun n => ⟨0, (5 : Int) * n + (1), (-1 : Int) * n + (-3)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-4), s.y + (-5)⟩
  goal := fun n s => (s.x + s.y) = (-5 : Int) * n + (-2)

def c_combined_04_07 : Int → State → Prop := fun n s => (s.x + s.y) = (4 : Int) * n + (-9 : Int) * s.i + (-2)

theorem c_combined_04_07_init : Initialization problem_combined_04 c_combined_04_07 := by
  intro n hn
  simp [problem_combined_04, c_combined_04_07] <;> omega

theorem c_combined_04_07_step : Preservation problem_combined_04 c_combined_04_07 := by
  intro n s hlo hhi h
  simp [problem_combined_04, c_combined_04_07] at * <;> omega

theorem c_combined_04_07_exit : Exit problem_combined_04 c_combined_04_07 := by
  intro n s hnonneg hexit h
  simp [problem_combined_04, c_combined_04_07, delayed] at * <;> omega

theorem c_combined_04_07_certificate : Certificate problem_combined_04 c_combined_04_07 :=
  ⟨c_combined_04_07_init, c_combined_04_07_step, c_combined_04_07_exit⟩

theorem proof_c_combined_04_07 (n : Nat) : problem_combined_04.goal n (atHead problem_combined_04.advance n (problem_combined_04.initial n)) :=
  certifiedExit problem_combined_04 c_combined_04_07 c_combined_04_07_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_combined_04_07

example : atHead problem_combined_04.advance 0 (problem_combined_04.initial 0) = ⟨0, (1), (-3)⟩ := by decide
example : atHead problem_combined_04.advance 1 (problem_combined_04.initial 1) = ⟨1, (2), (-9)⟩ := by decide
example : atHead problem_combined_04.advance 2 (problem_combined_04.initial 2) = ⟨2, (3), (-15)⟩ := by decide
example : atHead problem_combined_04.advance 3 (problem_combined_04.initial 3) = ⟨3, (4), (-21)⟩ := by decide
example : atHead problem_combined_04.advance 5 (problem_combined_04.initial 5) = ⟨5, (6), (-33)⟩ := by decide
example : atHead problem_combined_04.advance 8 (problem_combined_04.initial 8) = ⟨8, (9), (-51)⟩ := by decide

def problem_combined_05 : Problem where
  initial := fun n => ⟨0, (-3 : Int) * n + (-3), (-5 : Int) * n + (-5)⟩
  advance := fun s => ⟨s.i + 1, s.x + (3), s.y + (1)⟩
  goal := fun n s => (s.x - s.y) = (4 : Int) * n + (2)

def c_combined_05_10 : Int → State → Prop := fun n s => (s.x - s.y) = (2 : Int) * n + (2 : Int) * s.i + (2)

theorem c_combined_05_10_init : Initialization problem_combined_05 c_combined_05_10 := by
  intro n hn
  simp [problem_combined_05, c_combined_05_10] <;> omega

theorem c_combined_05_10_step : Preservation problem_combined_05 c_combined_05_10 := by
  intro n s hlo hhi h
  simp [problem_combined_05, c_combined_05_10] at * <;> omega

theorem c_combined_05_10_exit : Exit problem_combined_05 c_combined_05_10 := by
  intro n s hnonneg hexit h
  simp [problem_combined_05, c_combined_05_10, delayed] at * <;> omega

theorem c_combined_05_10_certificate : Certificate problem_combined_05 c_combined_05_10 :=
  ⟨c_combined_05_10_init, c_combined_05_10_step, c_combined_05_10_exit⟩

theorem proof_c_combined_05_10 (n : Nat) : problem_combined_05.goal n (atHead problem_combined_05.advance n (problem_combined_05.initial n)) :=
  certifiedExit problem_combined_05 c_combined_05_10 c_combined_05_10_certificate n (by rfl) (by intro s; rfl)
#print axioms proof_c_combined_05_10

example : atHead problem_combined_05.advance 0 (problem_combined_05.initial 0) = ⟨0, (-3), (-5)⟩ := by decide
example : atHead problem_combined_05.advance 1 (problem_combined_05.initial 1) = ⟨1, (-3), (-9)⟩ := by decide
example : atHead problem_combined_05.advance 2 (problem_combined_05.initial 2) = ⟨2, (-3), (-13)⟩ := by decide
example : atHead problem_combined_05.advance 3 (problem_combined_05.initial 3) = ⟨3, (-3), (-17)⟩ := by decide
example : atHead problem_combined_05.advance 5 (problem_combined_05.initial 5) = ⟨5, (-3), (-25)⟩ := by decide
example : atHead problem_combined_05.advance 8 (problem_combined_05.initial 8) = ⟨8, (-3), (-37)⟩ := by decide

def problem_delayed_00 : Problem where
  initial := fun n => ⟨0, (-5 : Int) * n + (-3), (5 : Int) * n + (5)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-4) + (3 : Int) * (if 2 ≤ s.i then 1 else 0), s.y + (-4)⟩
  goal := fun n s => s.x = (-9 : Int) * n + (-3) + (3 : Int) * delayed n

example : atHead problem_delayed_00.advance 0 (problem_delayed_00.initial 0) = ⟨0, (-3), (5)⟩ := by decide
example : atHead problem_delayed_00.advance 1 (problem_delayed_00.initial 1) = ⟨1, (-12), (6)⟩ := by decide
example : atHead problem_delayed_00.advance 2 (problem_delayed_00.initial 2) = ⟨2, (-21), (7)⟩ := by decide
example : atHead problem_delayed_00.advance 3 (problem_delayed_00.initial 3) = ⟨3, (-27), (8)⟩ := by decide
example : atHead problem_delayed_00.advance 5 (problem_delayed_00.initial 5) = ⟨5, (-39), (10)⟩ := by decide
example : atHead problem_delayed_00.advance 8 (problem_delayed_00.initial 8) = ⟨8, (-57), (13)⟩ := by decide

def problem_delayed_01 : Problem where
  initial := fun n => ⟨0, (2 : Int) * n + (-4), (-3 : Int) * n + (4)⟩
  advance := fun s => ⟨s.i + 1, s.x + (3) + (-2 : Int) * (if 2 ≤ s.i then 1 else 0), s.y + (4)⟩
  goal := fun n s => (s.x + s.y) = (6 : Int) * n + (0) + (-2 : Int) * delayed n

example : atHead problem_delayed_01.advance 0 (problem_delayed_01.initial 0) = ⟨0, (-4), (4)⟩ := by decide
example : atHead problem_delayed_01.advance 1 (problem_delayed_01.initial 1) = ⟨1, (1), (5)⟩ := by decide
example : atHead problem_delayed_01.advance 2 (problem_delayed_01.initial 2) = ⟨2, (6), (6)⟩ := by decide
example : atHead problem_delayed_01.advance 3 (problem_delayed_01.initial 3) = ⟨3, (9), (7)⟩ := by decide
example : atHead problem_delayed_01.advance 5 (problem_delayed_01.initial 5) = ⟨5, (15), (9)⟩ := by decide
example : atHead problem_delayed_01.advance 8 (problem_delayed_01.initial 8) = ⟨8, (24), (12)⟩ := by decide

def problem_delayed_02 : Problem where
  initial := fun n => ⟨0, (-2 : Int) * n + (-2), (-3 : Int) * n + (2)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-3) + (2 : Int) * (if 2 ≤ s.i then 1 else 0), s.y + (-2)⟩
  goal := fun n s => (s.x - s.y) = (0 : Int) * n + (-4) + (2 : Int) * delayed n

example : atHead problem_delayed_02.advance 0 (problem_delayed_02.initial 0) = ⟨0, (-2), (2)⟩ := by decide
example : atHead problem_delayed_02.advance 1 (problem_delayed_02.initial 1) = ⟨1, (-7), (-3)⟩ := by decide
example : atHead problem_delayed_02.advance 2 (problem_delayed_02.initial 2) = ⟨2, (-12), (-8)⟩ := by decide
example : atHead problem_delayed_02.advance 3 (problem_delayed_02.initial 3) = ⟨3, (-15), (-13)⟩ := by decide
example : atHead problem_delayed_02.advance 5 (problem_delayed_02.initial 5) = ⟨5, (-21), (-23)⟩ := by decide
example : atHead problem_delayed_02.advance 8 (problem_delayed_02.initial 8) = ⟨8, (-30), (-38)⟩ := by decide

def problem_delayed_03 : Problem where
  initial := fun n => ⟨0, (-2 : Int) * n + (-4), (2 : Int) * n + (-3)⟩
  advance := fun s => ⟨s.i + 1, s.x + (1) + (-2 : Int) * (if 2 ≤ s.i then 1 else 0), s.y + (-4)⟩
  goal := fun n s => s.x = (-1 : Int) * n + (-4) + (-2 : Int) * delayed n

example : atHead problem_delayed_03.advance 0 (problem_delayed_03.initial 0) = ⟨0, (-4), (-3)⟩ := by decide
example : atHead problem_delayed_03.advance 1 (problem_delayed_03.initial 1) = ⟨1, (-5), (-5)⟩ := by decide
example : atHead problem_delayed_03.advance 2 (problem_delayed_03.initial 2) = ⟨2, (-6), (-7)⟩ := by decide
example : atHead problem_delayed_03.advance 3 (problem_delayed_03.initial 3) = ⟨3, (-9), (-9)⟩ := by decide
example : atHead problem_delayed_03.advance 5 (problem_delayed_03.initial 5) = ⟨5, (-15), (-13)⟩ := by decide
example : atHead problem_delayed_03.advance 8 (problem_delayed_03.initial 8) = ⟨8, (-24), (-19)⟩ := by decide

def problem_delayed_04 : Problem where
  initial := fun n => ⟨0, (-4 : Int) * n + (2), (-1 : Int) * n + (5)⟩
  advance := fun s => ⟨s.i + 1, s.x + (-3) + (1 : Int) * (if 2 ≤ s.i then 1 else 0), s.y + (3)⟩
  goal := fun n s => (s.x + s.y) = (-5 : Int) * n + (7) + (1 : Int) * delayed n

example : atHead problem_delayed_04.advance 0 (problem_delayed_04.initial 0) = ⟨0, (2), (5)⟩ := by decide
example : atHead problem_delayed_04.advance 1 (problem_delayed_04.initial 1) = ⟨1, (-5), (7)⟩ := by decide
example : atHead problem_delayed_04.advance 2 (problem_delayed_04.initial 2) = ⟨2, (-12), (9)⟩ := by decide
example : atHead problem_delayed_04.advance 3 (problem_delayed_04.initial 3) = ⟨3, (-18), (11)⟩ := by decide
example : atHead problem_delayed_04.advance 5 (problem_delayed_04.initial 5) = ⟨5, (-30), (15)⟩ := by decide
example : atHead problem_delayed_04.advance 8 (problem_delayed_04.initial 8) = ⟨8, (-48), (21)⟩ := by decide

def problem_delayed_05 : Problem where
  initial := fun n => ⟨0, (2 : Int) * n + (3), (4 : Int) * n + (1)⟩
  advance := fun s => ⟨s.i + 1, s.x + (5) + (-3 : Int) * (if 2 ≤ s.i then 1 else 0), s.y + (5)⟩
  goal := fun n s => (s.x - s.y) = (-2 : Int) * n + (2) + (-3 : Int) * delayed n

example : atHead problem_delayed_05.advance 0 (problem_delayed_05.initial 0) = ⟨0, (3), (1)⟩ := by decide
example : atHead problem_delayed_05.advance 1 (problem_delayed_05.initial 1) = ⟨1, (10), (10)⟩ := by decide
example : atHead problem_delayed_05.advance 2 (problem_delayed_05.initial 2) = ⟨2, (17), (19)⟩ := by decide
example : atHead problem_delayed_05.advance 3 (problem_delayed_05.initial 3) = ⟨3, (21), (28)⟩ := by decide
example : atHead problem_delayed_05.advance 5 (problem_delayed_05.initial 5) = ⟨5, (29), (46)⟩ := by decide
example : atHead problem_delayed_05.advance 8 (problem_delayed_05.initial 8) = ⟨8, (41), (73)⟩ := by decide
