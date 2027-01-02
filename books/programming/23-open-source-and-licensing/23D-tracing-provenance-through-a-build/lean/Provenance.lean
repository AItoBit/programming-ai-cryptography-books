import Std

namespace Provenance

inductive Reach (edge : Nat → Nat → Prop) : Nat → Nat → Prop
  | direct {a b} : edge a b → Reach edge a b
  | prepend {a b c} : edge a b → Reach edge b c → Reach edge a c

theorem compose {edge : Nat → Nat → Prop} {a b c : Nat}
    (left : Reach edge a b) : Reach edge b c → Reach edge a c := by
  induction left with
  | direct e => exact fun right => Reach.prepend e right
  | prepend e _ ih => exact fun right => Reach.prepend e (ih right)

theorem contained {edge relation : Nat → Nat → Prop}
    (direct : ∀ a b, edge a b → relation a b)
    (step : ∀ a b c, edge a b → relation b c → relation a c)
    {a b : Nat} (path : Reach edge a b) : relation a b := by
  induction path with
  | direct e => exact direct _ _ e
  | prepend e _ ih => exact step _ _ _ e ih

abbrev reportEdge (a b : Nat) : Prop :=
  (a,b) ∈ [(0,1),(0,4),(1,2),(1,3)]
abbrev bundleEdge (a b : Nat) : Prop :=
  (a,b) ∈ [(0,1),(0,4),(1,2),(1,3)]

theorem report_three :
    Reach reportEdge 0 2 ∧ Reach reportEdge 0 3 ∧ Reach reportEdge 0 4 := by
  exact ⟨Reach.prepend (b := 1) (by decide) (Reach.direct (by decide)),
         Reach.prepend (b := 1) (by decide) (Reach.direct (by decide)),
         Reach.direct (by decide)⟩

theorem bundle_transitive : Reach bundleEdge 0 3 :=
  Reach.prepend (b := 1) (by decide) (Reach.direct (by decide))

def difference (left right : List Nat) : List Nat :=
  left.filter (fun node => !(right.contains node))

theorem report_label_gap :
    difference [2,3,5] [2,3,4] = [5] ∧ difference [2,3,4] [2,3,5] = [4] := by decide

theorem bundle_label_gap :
    difference [2,4,5,6] [2,3,4] = [5,6] ∧ difference [2,3,4] [2,4,5,6] = [3] := by decide

#print axioms compose
#print axioms contained
#print axioms report_three
#print axioms bundle_transitive
#print axioms report_label_gap
#print axioms bundle_label_gap
end Provenance
