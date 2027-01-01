import Init

namespace History45

structure Artifact where
  name : String
  version : Nat
  digest : String
  deriving DecidableEq

structure Report where
  model : Artifact
  dataset : Artifact

structure Graph where
  model : Artifact
  dataset : Artifact
  reports : List Report

structure Policy where
  model : Artifact
  dataset : Artifact

def binds (report : Report) (model dataset : Artifact) : Bool :=
  decide (report.model = model ∧ report.dataset = dataset)

def current (p : Policy) (graph : Graph) : Bool :=
  decide (graph.model = p.model) &&
  decide (graph.dataset = p.dataset) &&
  !graph.reports.isEmpty &&
  graph.reports.all (fun r => binds r graph.model graph.dataset)

def accepts (authentication shape : Bool) (p : Policy) (g : Graph) : Bool :=
  authentication && shape && current p g

theorem binding (r : Report) (m d : Artifact) :
    binds r m d = true ↔ r.model = m ∧ r.dataset = d := by
  simp [binds]

theorem acceptedReport (auth shape : Bool) (p : Policy) (g : Graph) (r : Report)
    (ok : accepts auth shape p g = true) (member : r ∈ g.reports) :
    r.model = p.model ∧ r.dataset = p.dataset := by
  have checked : current p g = true := (Bool.and_eq_true_iff.mp ok).2
  have parts := Bool.and_eq_true_iff.mp checked
  have roots := Bool.and_eq_true_iff.mp (Bool.and_eq_true_iff.mp parts.1).1
  have matchOne := List.all_eq_true.mp parts.2 r member
  have matched := (binding r g.model g.dataset).mp matchOne
  exact ⟨matched.1.trans (of_decide_eq_true roots.1),
    matched.2.trans (of_decide_eq_true roots.2)⟩

theorem requiresAuthentication (shape : Bool) (p : Policy) (g : Graph) :
    accepts false shape p g = false := by simp [accepts]

theorem requiresShape (auth : Bool) (p : Policy) (g : Graph) :
    accepts auth false p g = false := by simp [accepts]

theorem emptyRejected (a b : Bool) (p : Policy) (m d : Artifact) :
    accepts a b p ⟨m, d, []⟩ = false := by simp [accepts, current]

theorem staleRejected (a b : Bool) (p : Policy) (g : Graph) (r : Report)
    (h : r ∈ g.reports) (stale : r.model ≠ p.model ∨ r.dataset ≠ p.dataset) :
    accepts a b p g = false := by
  cases checked : accepts a b p g
  · rfl
  · have exactRefs := acceptedReport a b p g r checked h
    exact False.elim (stale.elim (fun no => no exactRefs.1) (fun no => no exactRefs.2))

def m : Artifact := ⟨"model", 2, "a"⟩
def d : Artifact := ⟨"dataset", 2, "b"⟩
def replaced : Artifact := ⟨"model", 2, "c"⟩
def p : Policy := ⟨m, d⟩

theorem currentFixture : accepts true true p ⟨m, d, [⟨m,d⟩]⟩ = true := by decide

theorem versionOnlyMisses :
    m.version = replaced.version ∧
    accepts true true p ⟨m, d, [⟨replaced,d⟩]⟩ = false := by decide

theorem mixedFixture :
    accepts true true p ⟨m, d, [⟨m,d⟩,⟨replaced,d⟩]⟩ = false := by decide

#print axioms binding
#print axioms acceptedReport
#print axioms requiresAuthentication
#print axioms requiresShape
#print axioms emptyRejected
#print axioms staleRejected
#print axioms currentFixture
#print axioms versionOnlyMisses
#print axioms mixedFixture

end History45
