package main

import (
	"bufio"
	"fmt"
	"os"
	"strconv"
	"strings"
	"time"
)

func work(x int64) int64 {
	for i := 0; i < 96; i++ {
		x = (17*x + 23) % 1000003
	}
	return x
}

func check(err error) {
	if err != nil {
		panic(err)
	}
}

func main() {
	if len(os.Args) != 6 {
		panic("expected input warmup period spans latency")
	}
	input, err := os.ReadFile(os.Args[1])
	check(err)
	warm, err := strconv.Atoi(os.Args[2])
	check(err)
	period, err := strconv.Atoi(os.Args[3])
	check(err)
	fields := strings.Fields(string(input))
	if warm < 0 || warm >= len(fields) || period < 0 {
		panic("invalid options")
	}
	values := make([]int64, len(fields))
	for i, raw := range fields {
		values[i], err = strconv.ParseInt(raw, 10, 64)
		check(err)
		if values[i] < 0 || values[i] >= 1000003 {
			panic("invalid payload")
		}
	}
	var warmSum, sum int64
	for _, x := range values[:warm] {
		warmSum += work(x)
	}
	file, err := os.Create(os.Args[4])
	check(err)
	spans := bufio.NewWriter(file)
	lat := make([]int64, len(fields)-warm)
	origin := time.Now()
	for i, x := range values[warm:] {
		start := time.Since(origin).Nanoseconds()
		sum += work(x)
		if period != 0 && i%period == 0 {
			end := time.Since(origin).Nanoseconds()
			_, err := fmt.Fprintf(spans, "%d,%d,%d\n", i, start, end)
			check(err)
		}
		lat[i] = time.Since(origin).Nanoseconds() - start
	}
	check(spans.Flush())
	check(file.Close())
	output, err := os.Create(os.Args[5])
	check(err)
	writer := bufio.NewWriter(output)
	for _, duration := range lat {
		_, err := fmt.Fprintln(writer, duration)
		check(err)
	}
	check(writer.Flush())
	check(output.Close())
	fmt.Printf("%d,%d\n", warmSum, sum)
}
