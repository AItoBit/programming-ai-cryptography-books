package main

import (
	"bufio"
	"fmt"
	"os"
	"strconv"
	"strings"
	"time"
)

type sink struct{ offers, applied, suppressed int }
type observation struct {
	ack    bool
	reason string
	sink   sink
}

func attempt(mode string, dedup bool, state sink) observation {
	effect := make(chan bool)
	committed := make(chan bool)
	ack := make(chan bool)
	exited := make(chan string, 1)
	go func() {
		reason := "normal"
		defer func() { exited <- reason }()
		if mode == "crash_before" {
			reason = "injected_before"
			return
		}
		effect <- true
		<-committed
		if mode == "crash_after" {
			reason = "injected_after"
			return
		}
		ack <- true
	}()
	timer := time.NewTimer(5 * time.Second)
	defer timer.Stop()
	acked := false
	for {
		select {
		case <-effect:
			state.offers++
			if dedup && state.applied > 0 {
				state.suppressed++
			} else {
				state.applied++
			}
			committed <- true
		case <-ack:
			acked = true
		case reason := <-exited:
			return observation{acked, reason, state}
		case <-timer.C:
			panic("worker timeout")
		}
	}
}

func trial(mode, policy string, i int) {
	expected := map[string]string{"clean": "normal", "crash_before": "injected_before", "crash_after": "injected_after"}
	if expected[mode] == "" || (policy != "plain" && policy != "dedup") {
		panic("unknown fixture")
	}
	dedup := policy == "dedup"
	result := attempt(mode, dedup, sink{})
	if result.reason != expected[mode] {
		panic("unexpected exit")
	}
	tries, elapsed := 1, int64(0)
	if !result.ack {
		start := time.Now()
		result = attempt("clean", dedup, result.sink)
		elapsed = time.Since(start).Nanoseconds()
		tries++
		if !result.ack || result.reason != "normal" {
			panic("retry failed")
		}
	}
	m := result.sink
	fmt.Printf("%s,%s,%d,%d,%d,%d,%d,%d,%d\n", mode, policy, i, tries, m.offers, m.applied, max(0, m.applied-1), m.suppressed, elapsed)
}

func main() {
	if len(os.Args) != 3 {
		panic("usage: router CASES REPETITIONS")
	}
	n, err := strconv.Atoi(os.Args[2])
	if err != nil || n < 1 || n > 300 {
		panic("invalid repetition count")
	}
	f, err := os.Open(os.Args[1])
	if err != nil {
		panic(err)
	}
	defer f.Close()
	lines := bufio.NewScanner(f)
	for lines.Scan() {
		fields := strings.Fields(lines.Text())
		if len(fields) != 2 {
			panic("invalid fixture row")
		}
		for i := 1; i <= n; i++ {
			trial(fields[0], fields[1], i)
		}
	}
	if err := lines.Err(); err != nil {
		panic(err)
	}
}
