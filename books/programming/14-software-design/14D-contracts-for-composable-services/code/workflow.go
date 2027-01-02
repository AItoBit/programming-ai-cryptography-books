package main

import (
    "encoding/csv"
    "fmt"
    "os"
    "strconv"
    "strings"
)

type state struct {
    phase string
    tries, reserved, charged int
}

type outcome string

const (
    ack outcome = "ack"
    drop outcome = "drop"
    lost outcome = "lost-ack"
)

func initial() state { return state{phase: "reserve"} }

func (s state) terminal() bool { return s.phase == "done" || s.phase == "aborted" }

func (s state) safe(n int) bool {
    return (s.phase == "reserve" || s.phase == "charge" || s.terminal()) &&
        s.tries >= 0 && s.tries <= n && (s.terminal() || s.tries < n) &&
        s.reserved >= 0 && s.reserved <= 1 && s.charged >= 0 && s.charged <= s.reserved &&
        (s.phase != "charge" || s.reserved == 1) &&
        (s.phase != "done" || s.reserved == 1 && s.charged == 1)
}

func step(s state, event outcome, budget int) state {
    if s.terminal() {
        panic("step after terminal")
    }
    if event == ack || event == lost {
        if s.phase == "reserve" {
            s.reserved = 1
        } else {
            s.charged = 1
        }
    }
    if event == ack {
        if s.phase == "reserve" {
            s.phase = "charge"
        } else {
            s.phase = "done"
        }
        s.tries = 0
        return s
    }
    s.tries++
    if s.tries == budget {
        s.phase = "aborted"
    }
    return s
}

func enumerate(w *csv.Writer, budget int, forced bool) {
    seen := map[state]bool{}
    complete, aborted, appliedAbort := 0, 0, 0
    var visit func(state, []string)
    visit = func(s state, history []string) {
        if !s.safe(budget) || len(history) > 2*budget {
            panic("invariant or bound failure")
        }
        seen[s] = true
        if s.terminal() {
            if s.phase == "done" {
                complete++
            } else {
                aborted++
                if s.charged == 1 {
                    appliedAbort++
                }
            }
            if err := w.Write([]string{strconv.Itoa(budget), strconv.FormatBool(forced),
                strings.Join(history, " "), s.phase, strconv.Itoa(s.reserved), strconv.Itoa(s.charged)}); err != nil {
                panic(err)
            }
            return
        }
        events := []outcome{ack, drop, lost}
        if forced && s.tries + 1 == budget {
            events = events[:1]
        }
        for _, event := range events {
            visit(step(s,event,budget), append(history,string(event)))
        }
    }
    visit(initial(), nil)
    if complete == 0 || ((aborted == 0) != forced) || (!forced && appliedAbort == 0) {
        panic("classification does not match the expected contract")
    }
    fmt.Printf("budget=%d force=%t states=%d done=%d aborted=%d charge-then-abort=%d\n",
        budget, forced, len(seen), complete, aborted, appliedAbort)
}

func main() {
    if len(os.Args) != 2 {
        panic("supply the history CSV path")
    }
    out, err := os.Create(os.Args[1])
    if err != nil {
        panic(err)
    }
    defer out.Close()
    w := csv.NewWriter(out)
    if err := w.Write([]string{"budget","force_last_ack","history","terminal","reserved","charged"}); err != nil {
        panic(err)
    }
    for budget := 1; budget <= 3; budget++ {
        for _, force := range []bool{false, true} {
            enumerate(w, budget, force)
        }
    }
    w.Flush()
    if err := w.Error(); err != nil {
        panic(err)
    }

    s := step(initial(), lost, 3)
    again := step(s, lost, 3)
    if again.reserved != 1 || again.tries != 2 || again.phase != "reserve" {
        panic("replay changed the reservation")
    }
    t := step(initial(), ack, 3)
    t = step(step(step(t,lost,3),lost,3),lost,3)
    if t.phase != "aborted" || t.charged != 1 {
        panic("lost-ack witness misclassified")
    }
}
