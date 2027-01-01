import Lean.Elab.Tactic.Omega

namespace Geometry
structure Bounds where
  x₀ : Int
  y₀ : Int
  x₁ : Int
  y₁ : Int
  deriving DecidableEq, Repr

structure Extent where
  x : Int
  y : Int
  w : Int
  h : Int
  deriving DecidableEq, Repr

def toExtent (b : Bounds) : Extent := ⟨b.x₀,b.y₀,b.x₁-b.x₀,b.y₁-b.y₀⟩
def toBounds (e : Extent) : Bounds := ⟨e.x,e.y,e.x+e.w,e.y+e.h⟩
def allowed (n : Int) : Prop := -1000000 ≤ n ∧ n ≤ 1000000

def make (b : Bounds) : Option Bounds :=
  if -1000000 ≤ b.x₀ ∧ b.x₀ ≤ b.x₁ ∧ b.x₁ ≤ 1000000 ∧
     -1000000 ≤ b.y₀ ∧ b.y₀ ≤ b.y₁ ∧ b.y₁ ≤ 1000000 then some b else none

def area (b : Bounds) : Int := (b.x₁-b.x₀)*(b.y₁-b.y₀)
def contains (b : Bounds) (x y : Int) : Prop :=
    b.x₀ ≤ x ∧ x < b.x₁ ∧ b.y₀ ≤ y ∧ y < b.y₁

def translate (b : Bounds) (dx dy : Int) : Bounds :=
  ⟨b.x₀+dx,b.y₀+dy,b.x₁+dx,b.y₁+dy⟩

def overlap (a b : Bounds) : Bounds :=
  ⟨max a.x₀ b.x₀,max a.y₀ b.y₀,min a.x₁ b.x₁,min a.y₁ b.y₁⟩

def intersect (a b : Bounds) : Option Bounds :=
  let c := overlap a b
  if c.x₀ < c.x₁ ∧ c.y₀ < c.y₁ then some c else none

theorem extentRoundTrip (b : Bounds) : toBounds (toExtent b) = b := by
  rcases b with ⟨a,b,c,d⟩
  simp [toBounds,toExtent]
  constructor <;> omega

theorem boundsRoundTrip (e : Extent) : toExtent (toBounds e) = e := by
  rcases e with ⟨a,b,c,d⟩
  simp [toBounds,toExtent]
  constructor <;> omega

theorem areaTranslation (b : Bounds) (dx dy : Int) :
    area (translate b dx dy) = area b := by
  have hx : b.x₁+dx-(b.x₀+dx) = b.x₁-b.x₀ := by omega
  have hy : b.y₁+dy-(b.y₀+dy) = b.y₁-b.y₀ := by omega
  simp [area,translate,hx,hy]

theorem containmentTranslation (b : Bounds) (dx dy x y : Int) :
    contains (translate b dx dy) (x+dx) (y+dy) ↔ contains b x y := by
  simp [contains,translate]

theorem intersectionCommutative (a b : Bounds) : intersect a b = intersect b a := by
  simp [intersect,overlap,Int.max_comm,Int.min_comm]

theorem modelEquivalence (b : Bounds) (x y : Int) :
    area (toBounds (toExtent b)) = area b ∧
    (contains (toBounds (toExtent b)) x y ↔ contains b x y) := by
  simp [extentRoundTrip]

def first : Bounds := ⟨0,0,3,2⟩

theorem exampleGeometry : area first = 6 ∧
    intersect first ⟨2,1,4,4⟩ = some ⟨2,1,3,2⟩ ∧
    intersect first ⟨3,0,5,2⟩ = none := by decide

theorem exampleBoundary :
    ¬contains first 3 1 ∧ contains first 0 0 := by
  simp [contains,first]

theorem exampleInvalid : make ⟨4,0,1,3⟩ = none ∧
    make (translate ⟨-1000000,-1000000,1000000,1000000⟩ 1 0) = none := by decide

theorem validArea (input b : Bounds) (success : make input = some b) :
    0 ≤ area b := by
  unfold make at success
  split at success
  · rename_i valid
    have eq := Option.some.inj success
    subst b
    exact Int.mul_nonneg (by have h := valid.2.1; omega) (by have h := valid.2.2.2.2.1; omega)
  · cases success

theorem incompatibleEdges (a b : Bounds) (apart : a.x₁ ≤ b.x₀) :
    intersect a b = none := by
  have lower : b.x₀ ≤ (overlap a b).x₀ := Int.le_max_right _ _
  have upper : (overlap a b).x₁ ≤ a.x₁ := Int.min_le_left _ _
  have empty : ¬ (overlap a b).x₀ < (overlap a b).x₁ := by omega
  simp [intersect,empty]

theorem representationIntersection (a b : Bounds) :
    intersect (toBounds (toExtent a)) (toBounds (toExtent b)) = intersect a b := by
  simp [extentRoundTrip]

#print axioms validArea
#print axioms incompatibleEdges
#print axioms representationIntersection
#print axioms extentRoundTrip
#print axioms boundsRoundTrip
#print axioms areaTranslation
#print axioms containmentTranslation
#print axioms intersectionCommutative
#print axioms modelEquivalence
#print axioms exampleGeometry
#print axioms exampleBoundary
#print axioms exampleInvalid
end Geometry
