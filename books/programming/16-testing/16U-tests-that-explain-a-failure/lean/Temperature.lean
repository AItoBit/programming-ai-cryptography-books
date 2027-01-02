import Std

namespace TemperatureLab

inductive Scale where
  | c | f | k

def slope : Scale → Int
  | .f => 500
  | _ => 900

def offset : Scale → Int
  | .c => 245835
  | .f => 229835
  | .k => 0

def encode (scale : Scale) (numerator denominator : Int) : Int :=
  slope scale * numerator + offset scale * denominator

def convert (source target : Scale) (n d : Int) : Int × Int :=
  (encode source n d - offset target * d, slope target * d)

def valid (scale : Scale) (n d : Int) : Bool :=
  decide (0 < d ∧ 0 ≤ encode scale n d)

theorem denominator_positive (source target : Scale) (n d : Int) (h : 0 < d) :
    0 < (convert source target n d).2 := by
  cases target <;> simp [convert, slope] <;> omega

theorem identity_formula (scale : Scale) (n d : Int) :
    convert scale scale n d = (slope scale * n, slope scale * d) := by
  simp [convert, encode]

theorem encode_after_conversion (source target : Scale) (n d : Int) :
    encode target (convert source target n d).1 (convert source target n d).2 =
      slope target * encode source n d := by
  cases source <;> cases target <;> simp [encode, convert, slope, offset] <;> omega

def expected (c : Int) := (convert .c .f c 1).1
def scaleFault (c : Int) := expected c + 100 * c
def offsetFault (c : Int) := expected c + 500

def firstMismatch (reference modified : Int → Int) : List Int → Option Int
  | [] => none
  | x :: xs => if reference x = modified x then firstMismatch reference modified xs else some x

theorem skip_agreement (reference modified : Int → Int) (x : Int) (xs : List Int)
    (agree : reference x = modified x) :
    firstMismatch reference modified (x :: xs) = firstMismatch reference modified xs := by
  simp [firstMismatch, agree]

def probes : List Int := [0, 1, -1, 2, -2, 10, -10]

theorem scale_solution :
    expected 0 = scaleFault 0 ∧
    expected 1 = 16900 ∧ scaleFault 1 = 17000 ∧
    firstMismatch expected scaleFault probes = some 1 := by decide

theorem offset_solution :
    expected 0 = 16000 ∧ offsetFault 0 = 16500 ∧
    firstMismatch expected offsetFault probes = some 0 := by decide

theorem freezing_solution : convert .f .c 32 1 = (0, 900) := by decide

theorem absolute_zero_solution :
    valid .c (-27315) 100 = true ∧ valid .c (-27316) 100 = false ∧
    convert .c .k (-27315) 100 = (0, 90000) := by decide

#print axioms denominator_positive
#print axioms identity_formula
#print axioms encode_after_conversion
#print axioms skip_agreement
#print axioms scale_solution
#print axioms offset_solution
#print axioms freezing_solution
#print axioms absolute_zero_solution

end TemperatureLab
