namespace DrawingEditor

structure Point where
  x : Int
  y : Int
  deriving DecidableEq, Repr

structure Bounds where
  left : Int
  top : Int
  right : Int
  bottom : Int
  deriving DecidableEq, Repr

def validBox (b : Bounds) : Bool :=
  decide (-1000 ≤ b.left ∧ b.left < b.right ∧ b.right ≤ 1000 ∧
          -1000 ≤ b.top ∧ b.top < b.bottom ∧ b.bottom ≤ 1000)

def fromDrag (a b : Point) : Bounds :=
  ⟨min a.x b.x, min a.y b.y, max a.x b.x, max a.y b.y⟩

def contains (b : Bounds) (p : Point) : Bool :=
  decide (b.left ≤ p.x ∧ p.x ≤ b.right ∧ b.top ≤ p.y ∧ p.y ≤ b.bottom)

def ellipseHit (b : Bounds) (p : Point) : Bool :=
  let w := b.right - b.left
  let h := b.bottom - b.top
  let dx := 2 * (p.x - b.left) - w
  let dy := 2 * (p.y - b.top) - h
  contains b p && decide (dx*dx*h*h + dy*dy*w*w ≤ w*w*h*h)

inductive Kind where
  | rect | ellipse
  deriving DecidableEq, Repr

structure Shape where
  id : Nat
  kind : Kind
  bounds : Bounds
  deriving DecidableEq, Repr

def hit (shape : Shape) (p : Point) : Bool :=
  match shape.kind with
  | .rect => contains shape.bounds p
  | .ellipse => ellipseHit shape.bounds p

def pick (p : Point) : List Shape → Option Shape
  | [] => none
  | current :: rest =>
    match pick p rest with
    | some upper => some upper
    | none => if hit current p then some current else none

theorem pickedMember (p : Point) (shapes : List Shape) (shape : Shape)
    (found : pick p shapes = some shape) : shape ∈ shapes ∧ hit shape p = true := by
  induction shapes with
  | nil => simp [pick] at found
  | cons current rest ih =>
    cases upper : pick p rest with
    | none =>
      by_cases touched : hit current p = true
      · have equal : current = shape := by simpa [pick, upper, touched] using found
        subst shape
        exact ⟨List.mem_cons_self, touched⟩
      · simp [pick, upper, touched] at found
    | some candidate =>
      have equal : candidate = shape := by simpa [pick, upper] using found
      subst shape
      have properties := ih upper
      exact ⟨List.mem_cons_of_mem _ properties.1, properties.2⟩

theorem pickTop (p : Point) (behind : List Shape) (front : Shape)
    (touched : hit front p = true) : pick p (behind ++ [front]) = some front := by
  induction behind with
  | nil => simp [pick, touched]
  | cons a rest ih => simp [pick, ih]

def shift (b : Bounds) (dx dy : Int) : Bounds :=
  ⟨b.left + dx, b.top + dy, b.right + dx, b.bottom + dy⟩

def moveShape (shapes : List Shape) (id : Nat) (dx dy : Int) : List Shape :=
  shapes.map fun shape =>
    if shape.id == id then {shape with bounds := shift shape.bounds dx dy} else shape

theorem movePreservesPaintOrder (shapes : List Shape) (id : Nat) (dx dy : Int) :
    (moveShape shapes id dx dy).map Shape.id = shapes.map Shape.id := by
  simp only [moveShape, List.map_map]
  congr 1
  funext shape
  simp only [Function.comp_apply]
  split <;> rfl

structure Scene where
  shapes : List Shape
  selected : Option Nat
  deriving DecidableEq, Repr

inductive Tool where
  | select | draw (kind : Kind)
  deriving DecidableEq, Repr

structure Editor where
  scene : Scene
  past : List Scene
  nextId : Nat
  tool : Tool
  deriving DecidableEq, Repr

def choose (editor : Editor) (tool : Tool) : Editor := {editor with tool := tool}

def commit (editor : Editor) (scene : Scene) : Editor :=
  {editor with scene := scene, past := editor.scene :: editor.past}

def undo (editor : Editor) : Editor :=
  match editor.past with
  | [] => editor
  | previous :: rest => {editor with scene := previous, past := rest}

theorem undoCommit (editor : Editor) (scene : Scene) :
    undo (commit editor scene) = editor := by
  cases editor
  rfl

theorem undoKeepsToolAndId (editor : Editor) :
    (undo editor).tool = editor.tool ∧ (undo editor).nextId = editor.nextId := by
  unfold undo
  cases editor.past <;> exact ⟨rfl, rfl⟩

def selectAt (scene : Scene) (p : Point) : Scene :=
  {scene with selected := (pick p scene.shapes).map Shape.id}

theorem selectionPreservesPaintOrder (scene : Scene) (p : Point) :
    (selectAt scene p).shapes = scene.shapes := rfl

def gesture (editor : Editor) (a b : Point) : Option Editor :=
  match editor.tool with
  | .draw kind =>
    let box := fromDrag a b
    if validBox box then
      let shape := ⟨editor.nextId, kind, box⟩
      let scene := ⟨editor.scene.shapes ++ [shape], some editor.nextId⟩
      some {commit editor scene with nextId := editor.nextId + 1}
    else none
  | .select =>
    if a == b then some {editor with scene := selectAt editor.scene a}
    else
      match pick a editor.scene.shapes with
      | none => some editor
      | some shape =>
        let dx := b.x - a.x
        let dy := b.y - a.y
        if validBox (shift shape.bounds dx dy) then
          some (commit editor ⟨moveShape editor.scene.shapes shape.id dx dy, some shape.id⟩)
        else none

def paintOrder (scene : Scene) : List Nat := scene.shapes.map Shape.id

theorem switchPreservesScene (editor : Editor) (tool : Tool) :
    (choose editor tool).scene = editor.scene := rfl

theorem shiftKeepsSize (b : Bounds) (dx dy : Int) :
    (shift b dx dy).right - (shift b dx dy).left = b.right - b.left ∧
    (shift b dx dy).bottom - (shift b dx dy).top = b.bottom - b.top := by
  unfold shift
  simp only
  constructor <;> omega

theorem freshIdFree (scene : Scene) (next : Nat)
    (prior : ∀ shape ∈ scene.shapes, shape.id < next) :
    next ∉ paintOrder scene := by
  intro used
  obtain ⟨shape, member, equal⟩ := List.mem_map.mp used
  have bound := prior shape member
  omega

theorem freshAppendPreservesBound (shapes : List Shape) (added : Shape) (next : Nat)
    (prior : ∀ shape ∈ shapes, shape.id < next) (fresh : added.id = next) :
    ∀ shape ∈ shapes ++ [added], shape.id < next + 1 := by
  intro shape member
  rcases List.mem_append.mp member with old | new
  · have bound := prior shape old
    omega
  · have equal : shape = added := by simpa using new
    subst shape
    omega

def empty : Editor := ⟨⟨[], none⟩, [], 1, .select⟩

def overlap : Editor := ((fun state => do
  let state ← gesture (choose state (.draw .rect)) ⟨8,8⟩ ⟨0,0⟩
  let state ← gesture (choose state (.draw .ellipse)) ⟨2,2⟩ ⟨8,8⟩
  pure (choose state .select)) empty).getD empty

theorem exerciseOverlap :
    ((pick ⟨2,2⟩ overlap.scene.shapes).map Shape.id) = some 1 ∧
    ((pick ⟨5,5⟩ overlap.scene.shapes).map Shape.id) = some 2 := by decide

theorem exerciseMoveAndUndo :
    (gesture overlap ⟨5,5⟩ ⟨6,7⟩).map (fun moved =>
      (moved.scene.shapes.map Shape.id, (undo moved).scene)) =
    some ([1,2], overlap.scene) := by decide

theorem exerciseNewBranch :
    (gesture (choose (undo (undo overlap)) (.draw .ellipse)) ⟨-4,-3⟩ ⟨1,2⟩).map
      (fun created => created.scene.selected) = some (some 3) := by decide

theorem exerciseRejected :
    gesture (choose empty (.draw .rect)) ⟨0,0⟩ ⟨0,9⟩ = none ∧
    gesture (choose empty (.draw .ellipse)) ⟨0,0⟩ ⟨1001,9⟩ = none := by decide

theorem doubledOffsetBound (left right x : Int)
    (ordered : left ≤ x ∧ x ≤ right) (width : right - left ≤ 2000) :
    -2000 ≤ 2*(x-left)-(right-left) ∧ 2*(x-left)-(right-left) ≤ 2000 := by omega

theorem ellipseIntermediateFits (dx dy w h : Nat)
    (hdx : dx ≤ 2000) (hdy : dy ≤ 2000) (hw : w ≤ 2000) (hh : h ≤ 2000) :
    dx*dx*h*h + dy*dy*w*w < 2^63 := by
  have left := Nat.mul_le_mul (Nat.mul_le_mul (Nat.mul_le_mul hdx hdx) hh) hh
  have right := Nat.mul_le_mul (Nat.mul_le_mul (Nat.mul_le_mul hdy hdy) hw) hw
  calc
    _ ≤ 2000*2000*2000*2000 + 2000*2000*2000*2000 := Nat.add_le_add left right
    _ < 2^63 := by decide

theorem exerciseOddCenter :
    let b := fromDrag ⟨-4,-3⟩ ⟨1,2⟩
    b.left + b.right = -3 ∧ b.top + b.bottom = -1 ∧
    b.right - b.left = 5 ∧ b.bottom - b.top = 5 := by decide

#print axioms switchPreservesScene
#print axioms shiftKeepsSize
#print axioms freshIdFree
#print axioms freshAppendPreservesBound
#print axioms exerciseOddCenter
#print axioms pickedMember
#print axioms pickTop
#print axioms movePreservesPaintOrder
#print axioms undoCommit
#print axioms undoKeepsToolAndId
#print axioms selectionPreservesPaintOrder
#print axioms exerciseOverlap
#print axioms exerciseMoveAndUndo
#print axioms exerciseNewBranch
#print axioms exerciseRejected
#print axioms doubledOffsetBound
#print axioms ellipseIntermediateFits
end DrawingEditor
