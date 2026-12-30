import Bounds

open Tile
namespace Cases

-- development / 8 x 16
def case0_plain : Cert := ⟨8,16,1,1,128,128,false⟩
theorem case0_plain_check : check case0_plain = true := by decide
theorem case0_plain_safe (r s : Nat) (v : visits case0_plain r s) :
    r * case0_plain.cols + s < case0_plain.src ∧ r * case0_plain.cols + s < case0_plain.dst :=
  access_safe case0_plain_check v
def case0_masked : Cert := ⟨8,16,1,1,128,128,true⟩
theorem case0_masked_check : check case0_masked = true := by decide
theorem case0_masked_safe (r s : Nat) (v : visits case0_masked r s) :
    r * case0_masked.cols + s < case0_masked.src ∧ r * case0_masked.cols + s < case0_masked.dst :=
  access_safe case0_masked_check v

-- development / 2 x 3
def case1_plain : Cert := ⟨2,3,1,1,6,6,false⟩
theorem case1_plain_check : check case1_plain = false := by decide
def case1_masked : Cert := ⟨2,3,1,1,6,6,true⟩
theorem case1_masked_check : check case1_masked = true := by decide
theorem case1_masked_safe (r s : Nat) (v : visits case1_masked r s) :
    r * case1_masked.cols + s < case1_masked.src ∧ r * case1_masked.cols + s < case1_masked.dst :=
  access_safe case1_masked_check v

-- development / 9 x 17
def case2_plain : Cert := ⟨9,17,2,2,153,153,false⟩
theorem case2_plain_check : check case2_plain = false := by decide
def case2_masked : Cert := ⟨9,17,2,2,153,153,true⟩
theorem case2_masked_check : check case2_masked = true := by decide
theorem case2_masked_safe (r s : Nat) (v : visits case2_masked r s) :
    r * case2_masked.cols + s < case2_masked.src ∧ r * case2_masked.cols + s < case2_masked.dst :=
  access_safe case2_masked_check v

-- development / 17 x 21
def case3_plain : Cert := ⟨17,21,3,2,357,357,false⟩
theorem case3_plain_check : check case3_plain = false := by decide
def case3_masked : Cert := ⟨17,21,3,2,357,357,true⟩
theorem case3_masked_check : check case3_masked = true := by decide
theorem case3_masked_safe (r s : Nat) (v : visits case3_masked r s) :
    r * case3_masked.cols + s < case3_masked.src ∧ r * case3_masked.cols + s < case3_masked.dst :=
  access_safe case3_masked_check v

-- holdout / 1 x 1
def case4_plain : Cert := ⟨1,1,1,1,1,1,false⟩
theorem case4_plain_check : check case4_plain = false := by decide
def case4_masked : Cert := ⟨1,1,1,1,1,1,true⟩
theorem case4_masked_check : check case4_masked = true := by decide
theorem case4_masked_safe (r s : Nat) (v : visits case4_masked r s) :
    r * case4_masked.cols + s < case4_masked.src ∧ r * case4_masked.cols + s < case4_masked.dst :=
  access_safe case4_masked_check v

-- holdout / 7 x 16
def case5_plain : Cert := ⟨7,16,1,1,112,112,false⟩
theorem case5_plain_check : check case5_plain = false := by decide
def case5_masked : Cert := ⟨7,16,1,1,112,112,true⟩
theorem case5_masked_check : check case5_masked = true := by decide
theorem case5_masked_safe (r s : Nat) (v : visits case5_masked r s) :
    r * case5_masked.cols + s < case5_masked.src ∧ r * case5_masked.cols + s < case5_masked.dst :=
  access_safe case5_masked_check v

-- holdout / 8 x 15
def case6_plain : Cert := ⟨8,15,1,1,120,120,false⟩
theorem case6_plain_check : check case6_plain = false := by decide
def case6_masked : Cert := ⟨8,15,1,1,120,120,true⟩
theorem case6_masked_check : check case6_masked = true := by decide
theorem case6_masked_safe (r s : Nat) (v : visits case6_masked r s) :
    r * case6_masked.cols + s < case6_masked.src ∧ r * case6_masked.cols + s < case6_masked.dst :=
  access_safe case6_masked_check v

-- holdout / 8 x 32
def case7_plain : Cert := ⟨8,32,1,2,256,256,false⟩
theorem case7_plain_check : check case7_plain = true := by decide
theorem case7_plain_safe (r s : Nat) (v : visits case7_plain r s) :
    r * case7_plain.cols + s < case7_plain.src ∧ r * case7_plain.cols + s < case7_plain.dst :=
  access_safe case7_plain_check v
def case7_masked : Cert := ⟨8,32,1,2,256,256,true⟩
theorem case7_masked_check : check case7_masked = true := by decide
theorem case7_masked_safe (r s : Nat) (v : visits case7_masked r s) :
    r * case7_masked.cols + s < case7_masked.src ∧ r * case7_masked.cols + s < case7_masked.dst :=
  access_safe case7_masked_check v

-- holdout / 9 x 31
def case8_plain : Cert := ⟨9,31,2,2,279,279,false⟩
theorem case8_plain_check : check case8_plain = false := by decide
def case8_masked : Cert := ⟨9,31,2,2,279,279,true⟩
theorem case8_masked_check : check case8_masked = true := by decide
theorem case8_masked_safe (r s : Nat) (v : visits case8_masked r s) :
    r * case8_masked.cols + s < case8_masked.src ∧ r * case8_masked.cols + s < case8_masked.dst :=
  access_safe case8_masked_check v

-- holdout / 16 x 16
def case9_plain : Cert := ⟨16,16,2,1,256,256,false⟩
theorem case9_plain_check : check case9_plain = true := by decide
theorem case9_plain_safe (r s : Nat) (v : visits case9_plain r s) :
    r * case9_plain.cols + s < case9_plain.src ∧ r * case9_plain.cols + s < case9_plain.dst :=
  access_safe case9_plain_check v
def case9_masked : Cert := ⟨16,16,2,1,256,256,true⟩
theorem case9_masked_check : check case9_masked = true := by decide
theorem case9_masked_safe (r s : Nat) (v : visits case9_masked r s) :
    r * case9_masked.cols + s < case9_masked.src ∧ r * case9_masked.cols + s < case9_masked.dst :=
  access_safe case9_masked_check v

-- holdout / 16 x 33
def case10_plain : Cert := ⟨16,33,2,3,528,528,false⟩
theorem case10_plain_check : check case10_plain = false := by decide
def case10_masked : Cert := ⟨16,33,2,3,528,528,true⟩
theorem case10_masked_check : check case10_masked = true := by decide
theorem case10_masked_safe (r s : Nat) (v : visits case10_masked r s) :
    r * case10_masked.cols + s < case10_masked.src ∧ r * case10_masked.cols + s < case10_masked.dst :=
  access_safe case10_masked_check v

-- holdout / 23 x 47
def case11_plain : Cert := ⟨23,47,3,3,1081,1081,false⟩
theorem case11_plain_check : check case11_plain = false := by decide
def case11_masked : Cert := ⟨23,47,3,3,1081,1081,true⟩
theorem case11_masked_check : check case11_masked = true := by decide
theorem case11_masked_safe (r s : Nat) (v : visits case11_masked r s) :
    r * case11_masked.cols + s < case11_masked.src ∧ r * case11_masked.cols + s < case11_masked.dst :=
  access_safe case11_masked_check v

-- holdout / 24 x 64
def case12_plain : Cert := ⟨24,64,3,4,1536,1536,false⟩
theorem case12_plain_check : check case12_plain = true := by decide
theorem case12_plain_safe (r s : Nat) (v : visits case12_plain r s) :
    r * case12_plain.cols + s < case12_plain.src ∧ r * case12_plain.cols + s < case12_plain.dst :=
  access_safe case12_plain_check v
def case12_masked : Cert := ⟨24,64,3,4,1536,1536,true⟩
theorem case12_masked_check : check case12_masked = true := by decide
theorem case12_masked_safe (r s : Nat) (v : visits case12_masked r s) :
    r * case12_masked.cols + s < case12_masked.src ∧ r * case12_masked.cols + s < case12_masked.dst :=
  access_safe case12_masked_check v

-- holdout / 31 x 65
def case13_plain : Cert := ⟨31,65,4,5,2015,2015,false⟩
theorem case13_plain_check : check case13_plain = false := by decide
def case13_masked : Cert := ⟨31,65,4,5,2015,2015,true⟩
theorem case13_masked_check : check case13_masked = true := by decide
theorem case13_masked_safe (r s : Nat) (v : visits case13_masked r s) :
    r * case13_masked.cols + s < case13_masked.src ∧ r * case13_masked.cols + s < case13_masked.dst :=
  access_safe case13_masked_check v

-- holdout / 32 x 128
def case14_plain : Cert := ⟨32,128,4,8,4096,4096,false⟩
theorem case14_plain_check : check case14_plain = true := by decide
theorem case14_plain_safe (r s : Nat) (v : visits case14_plain r s) :
    r * case14_plain.cols + s < case14_plain.src ∧ r * case14_plain.cols + s < case14_plain.dst :=
  access_safe case14_plain_check v
def case14_masked : Cert := ⟨32,128,4,8,4096,4096,true⟩
theorem case14_masked_check : check case14_masked = true := by decide
theorem case14_masked_safe (r s : Nat) (v : visits case14_masked r s) :
    r * case14_masked.cols + s < case14_masked.src ∧ r * case14_masked.cols + s < case14_masked.dst :=
  access_safe case14_masked_check v

-- holdout / 257 x 513
def case15_plain : Cert := ⟨257,513,33,33,131841,131841,false⟩
theorem case15_plain_check : check case15_plain = false := by decide
def case15_masked : Cert := ⟨257,513,33,33,131841,131841,true⟩
theorem case15_masked_check : check case15_masked = true := by decide
theorem case15_masked_safe (r s : Nat) (v : visits case15_masked r s) :
    r * case15_masked.cols + s < case15_masked.src ∧ r * case15_masked.cols + s < case15_masked.dst :=
  access_safe case15_masked_check v

def heldOut : List (Cert × Cert) := [
  (case4_plain, case4_masked),
  (case5_plain, case5_masked),
  (case6_plain, case6_masked),
  (case7_plain, case7_masked),
  (case8_plain, case8_masked),
  (case9_plain, case9_masked),
  (case10_plain, case10_masked),
  (case11_plain, case11_masked),
  (case12_plain, case12_masked),
  (case13_plain, case13_masked),
  (case14_plain, case14_masked),
  (case15_plain, case15_masked)]

end Cases
