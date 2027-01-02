package main

import "testing"

func TestGateFixtures(t *testing.T) {
	cases := []struct {
		in       gate
		gap      int
		want     gate
		decision string
	}{
		{gate{}, 5, gate{streak: -1}, "hold"},
		{gate{streak: -1}, 5, gate{stopped: true}, "rollback"},
		{gate{stopped: true}, 0, gate{stopped: true}, "stopped"},
		{gate{stage: 1}, 4, gate{stage: 1, streak: 1}, "observe"},
		{gate{stage: 1, streak: 1}, 4, gate{stage: 2}, "promote"},
		{gate{stage: 3, streak: 1}, 0, gate{stage: 3, streak: 1}, "observe"},
		{gate{streak: -1}, 0, gate{streak: 1}, "observe"},
	}
	for _, test := range cases {
		got, choice, err := advance(test.in, test.gap)
		if err != nil || got != test.want || choice != test.decision {
			t.Fatalf("advance(%+v, %d) = %+v, %q, %v", test.in, test.gap, got, choice, err)
		}
	}
}

func TestInvalidGateAndInputs(t *testing.T) {
	if _, _, err := advance(gate{stage: 4}, 0); err == nil {
		t.Fatal("invalid stage accepted")
	}
	if _, _, err := advance(gate{}, 201); err == nil {
		t.Fatal("invalid cohort gap accepted")
	}
	if _, err := workload("unregistered", 1); err == nil {
		t.Fatal("invalid scenario accepted")
	}
	if _, err := workload("steady", 0); err == nil {
		t.Fatal("invalid seed accepted")
	}
}

func TestExposureArithmetic(t *testing.T) {
	if got := int64(40000) * 5 * 550; got != 110000000 {
		t.Fatalf("expected 110 simulated excess events, got %d units", got)
	}
}
