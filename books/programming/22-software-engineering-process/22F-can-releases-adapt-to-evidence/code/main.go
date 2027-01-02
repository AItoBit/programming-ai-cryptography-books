package main

import (
	"encoding/csv"
	"fmt"
	"os"
	"strconv"
)

const (
	hours  = 16
	sample = 200
)

var shares = [...]int{5, 20, 50, 100}
var windows = [...]string{"steady", "common_shock", "early_harm", "late_harm", "weak_harm"}

type gate struct {
	stage   int
	streak  int
	stopped bool
}

func advance(current gate, delta int) (gate, string, error) {
	if current.stage < 0 || current.stage >= len(shares) || current.streak < -1 || current.streak > 1 {
		return current, "", fmt.Errorf("invalid stage or streak")
	}
	if current.stopped {
		return current, "stopped", nil
	}
	if delta < -sample || delta > sample {
		return current, "", fmt.Errorf("delta outside the two cohort counts")
	}
	if delta >= 5 {
		if current.streak == -1 {
			return gate{stage: current.stage, stopped: true}, "rollback", nil
		}
		return gate{stage: current.stage, streak: -1}, "hold", nil
	}
	if current.streak == 1 && current.stage < 3 {
		return gate{stage: current.stage + 1}, "promote", nil
	}
	return gate{stage: current.stage, streak: 1}, "observe", nil
}

func draw(state int64) int64 {
	return (state * 16807) % 2147483647
}

type observation struct {
	demand  int
	excess  int
	control int
	canary  int
}

func workload(scenario string, seed int) ([hours]observation, error) {
	var result [hours]observation
	known := false
	for _, name := range windows {
		known = known || scenario == name
	}
	if !known || seed < 1 || seed > 60 {
		return result, fmt.Errorf("require known scenario and seed 1..60")
	}
	state := int64(seed)
	for hour := range result {
		state = draw(state)
		row := observation{demand: 20000 + int(state%30001)}
		common := 100
		if scenario == "common_shock" && hour >= 4 && hour < 8 {
			common += 450
		}
		switch scenario {
		case "early_harm":
			row.excess = 550
		case "late_harm":
			if hour >= 6 {
				row.excess = 550
			}
		case "weak_harm":
			row.excess = 120
		}
		for i := 0; i < sample; i++ {
			state = draw(state)
			if state%10000 < int64(common) {
				row.control++
			}
			state = draw(state)
			if state%10000 < int64(common+row.excess) {
				row.canary++
			}
		}
		result[hour] = row
	}
	return result, nil
}

func emit(w *csv.Writer, scenario string, seed int, policy string) error {
	if policy != "fixed" && policy != "adaptive" {
		return fmt.Errorf("unknown policy")
	}
	observations, err := workload(scenario, seed)
	if err != nil {
		return err
	}
	g := gate{}
	for hour, row := range observations {
		var share int
		var decision string
		switch {
		case policy == "fixed":
			share, decision = shares[min(hour/2, 3)], "scheduled"
		case g.stopped:
			share, decision = 0, "stopped"
			row.control, row.canary = -1, -1
		default:
			share = shares[g.stage]
			g, decision, err = advance(g, row.canary-row.control)
			if err != nil {
				return err
			}
		}
		impact := int64(row.demand) * int64(share) * int64(row.excess)
		err = w.Write([]string{
			scenario, strconv.Itoa(seed), policy, strconv.Itoa(hour), strconv.Itoa(share),
			strconv.Itoa(row.demand), strconv.Itoa(row.excess), strconv.Itoa(row.control),
			strconv.Itoa(row.canary), decision, strconv.FormatInt(impact, 10),
		})
		if err != nil {
			return err
		}
	}
	return nil
}

func ledger(w *csv.Writer) error {
	if err := w.Write([]string{"scenario", "seed", "policy", "hour", "share", "requests",
		"excess_bps", "control_errors", "canary_errors", "decision", "impact_units"}); err != nil {
		return err
	}
	for _, scenario := range windows {
		for seed := 1; seed <= 60; seed++ {
			for _, policy := range []string{"fixed", "adaptive"} {
				if err := emit(w, scenario, seed, policy); err != nil {
					return err
				}
			}
		}
	}
	w.Flush()
	return w.Error()
}

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "usage: rollout ledger.csv")
		os.Exit(2)
	}
	file, err := os.Create(os.Args[1])
	if err == nil {
		err = ledger(csv.NewWriter(file))
		closeErr := file.Close()
		if err == nil {
			err = closeErr
		}
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
