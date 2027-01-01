package main

import (
	"bufio"
	"fmt"
	"os"
	"runtime"
	"strconv"
	"time"
)

func bound(text string, low, high int) int {
	value, err := strconv.Atoi(text)
	if err != nil || value < low || value > high {
		panic("dimension out of range")
	}
	return value
}

func put(ring [][]byte, width, i int) {
	payload := make([]byte, width)
	for j := range payload {
		payload[j] = byte(i % 251)
	}
	ring[i%len(ring)] = payload
}

func main() {
	if len(os.Args) != 5 {
		panic("slots width warmup measured")
	}
	slots := bound(os.Args[1], 1, 1024)
	width := bound(os.Args[2], 1, 65536)
	warmup := bound(os.Args[3], 0, 100000)
	measured := bound(os.Args[4], 1, 100000)
	ring := make([][]byte, slots)
	samples := make([]int64, measured)

	for i := 0; i < warmup; i++ {
		put(ring, width, i)
	}
	var before, after runtime.MemStats
	runtime.ReadMemStats(&before)
	for k := 0; k < measured; k++ {
		start := time.Now()
		put(ring, width, warmup+k)
		samples[k] = time.Since(start).Nanoseconds()
	}
	runtime.ReadMemStats(&after)

	var live, checksum uint64
	for _, payload := range ring {
		live += uint64(len(payload))
		for _, value := range payload {
			checksum += uint64(value)
		}
	}
	fmt.Printf("ready,%d,%d,0,0\n", live, checksum)
	gate, err := bufio.NewReader(os.Stdin).ReadByte()
	if err != nil || gate != '\n' {
		panic("gate closed without newline")
	}
	runtime.KeepAlive(ring)

	out := bufio.NewWriter(os.Stdout)
	for _, sample := range samples {
		fmt.Fprintf(out, "sample,%d\n", sample)
	}
	history := uint32(len(after.PauseNs))
	first := max(before.NumGC, after.NumGC-min(after.NumGC, history))
	for cycle := first; cycle < after.NumGC; cycle++ {
		fmt.Fprintf(out, "gc,%d\n", after.PauseNs[cycle%history])
	}
	fmt.Fprintf(out, "count,%d\n", after.NumGC-before.NumGC)
	if err := out.Flush(); err != nil {
		panic(err)
	}
}
